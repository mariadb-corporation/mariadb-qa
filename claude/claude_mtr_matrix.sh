#!/bin/bash
# Created by Claude, for Claude work at MariaDB
# Run one MTR testcase against every gendirs.sh BASEDIR and write a Bug Detection Matrix.
# Complements /test/mtr_testrun.sh: it takes a suite-qualified test name, so a test in
# suite/galera (or any other suite) is reachable, and it runs the builds in parallel.

SCRIPT_NAME="$(basename "${0}")"

if [ -z "${1}" ]; then
  echo
  echo "Expected usage:"
  echo "  ${SCRIPT_NAME} {MTR testcase} [suite] [gendirs.sh options] [parallel jobs]"
  echo "For example:"
  echo "  ${SCRIPT_NAME} MDEV-12345.test"
  echo "  ${SCRIPT_NAME} galera_ctas_partition.test galera '' 6"
  echo "  ${SCRIPT_NAME} MDEV-12345.test main SAN 4"
  echo
  echo "* The gendirs.sh option picks the build set: empty for the CS, ES and MySQL"
  echo "  builds without a sanitizer, SAN for the UBASAN builds, MSAN for MSAN, TSAN"
  echo "  for TSAN, VAL for Valgrind, GAL for Galera, M or MDEV for the feature builds,"
  echo "  and ALL for the default set plus the sanitizer, Galera and monty builds."
  echo "* ./mtra is used whenever the BASEDIR has it, so the ASAN, UBSAN, MSAN and TSAN"
  echo "  options are set. A BASEDIR without ./mtra falls back to ./mtr."
  echo "* The testcase is copied into every BASEDIR, under a name of its own made with"
  echo "  mktemp, and the copy is removed after the run. With no suite, or with main, it"
  echo "  goes to the main suite; with another suite it goes to that suite's t/ directory,"
  echo "  or to the suite directory itself for a flat suite such as maria or mariabackup,"
  echo "  and MTR is called as 'suite.test', which is the only way a non-main test is"
  echo "  selected."
  echo "* A matching .result file beside the testcase is copied to the suite's r/ directory,"
  echo "  or next to the testcase for a flat suite."
  echo "* The other files that MTR reads beside a testcase are copied next to it: .cnf, .opt,"
  echo "  -master.opt, -slave.opt and .combinations."
  echo "* A first line '# Run with: ./mtr --mysqld=--<option> <test>' in the testcase gives"
  echo "  each --mysqld= word on that line to every MTR run, one word per option."
  echo "* MySQL 8.0 and later have no include/have_innodb.inc, so that line of the copy is"
  echo "  left empty there. They also refuse a test with no .result, so with none they"
  echo "  run with --nocheck-testcases."
  echo "* The testcase must be reverse-gated: it fails while the bug is present and passes"
  echo "  once it is fixed. Without that every row reads 'No'."
  echo "* A row reads 'No (gate did not trigger)' when the statement the gate expects to"
  echo "  fail did not fail, so that build does not have the bug. A 'Yes' carries the line"
  echo "  it failed on, so a row that stopped earlier than the others stands out."
  echo "* Give the testcase a non-generic name so MTR selects one test only."
  echo "* Each sweep has a directory of its own, /tmp/mtr_matrix_<10 digits>, which holds the"
  echo "  MTR var directory of every BASEDIR. The var directory in a BASEDIR is not used, so"
  echo "  sweeps can run at the same time, and beside an MTR run in a BASEDIR. MySQL is the"
  echo "  exception: its MTR removes the var directory in the BASEDIR when it is given"
  echo "  another one."
  echo "* That directory is removed when the sweep ends. A sweep that is stopped first ends"
  echo "  the MTR runs it still has."
  echo "* Set WSREP_PROVIDER before running a galera-suite test."
  echo "* Default parallel jobs is 48, capped at the number of BASEDIRs, so a normal"
  echo "  sweep runs in one wave."
  echo "* Each job has 30 ports of its own, from 5020 to 8979, under a lock that all sweeps"
  echo "  and all claude_mtr_run.sh runs share. So the jobs do not collide with each other,"
  echo "  with another sweep, with such a run, nor with another MTR run on this box. These"
  echo "  ports are below the ones that the kernel gives to client connections, so no such"
  echo "  connection can keep a server from starting."
  echo "* To run MTR in one BASEDIR only, use claude_mtr_run.sh."
  exit 1
elif [ ! -r "${1}" ]; then
  echo "Assert: ${1} could not be read by this script"
  exit 1
elif [ ! -r /test/gendirs.sh ]; then
  echo "Assert: /test/gendirs.sh could not be read by this script. It is required."
  exit 1
fi

TESTFILE="$(readlink -f "${1}")"
TEST="$(basename "${TESTFILE}" .test)"
SUITE="${2}"
[ "${SUITE}" = main ] && SUITE=    # the main suite is the one that takes no suite name
GENOPT="${3}"
JOBS="${4:-48}"
REPORT="${PWD}/report.log"

if [ -z "${SUITE}" ]; then MTRTEST="${TEST}"; else MTRTEST="${SUITE}.${TEST}"; fi

# A testcase that needs a server option names it on its first line, as
# '# Run with: ./mtr --mysqld=--<option> <test>', so each --mysqld= word there goes to MTR
MYSQLD_OPTS=()
if head -n1 "${TESTFILE}" | grep -q '^# Run with:'; then
  read -r -a MYSQLD_OPTS <<< "$(head -n1 "${TESTFILE}" | grep -oE -- '--mysqld=[^[:space:]]+' | tr '\n' ' ')"
fi

export MTR_PRINT_CORE=no    # skip MTR's slow inline gdb; the matrix stage uses ~/t on saved cores
export DEBUGINFOD_URLS=     # Ubuntu sets this system-wide; llvm-symbolizer then stalls per SAN report

# The lists, the MTR output and the MTR var directories of a sweep go below WORK, a
# directory of its own with a random name, so a sweep shares none of them with another
# one. It is in /tmp whatever TMPDIR is, as a server does not start on a socket path of
# over 107 characters. The name holds digits only: ~/t and the version helper read the
# build from the path they run in, and a random letter sequence such as MD or SAN would
# be read as part of it.
WORK="/tmp/mtr_matrix_$("${HOME}/mariadb-qa/random" --digits 10)"
if ! mkdir -m 700 "${WORK}"; then
  echo "Assert: ${WORK} could not be created"
  exit 1
fi
# Every copy made in a BASEDIR is listed in copies, so a sweep that is stopped part way
# removes them as well. Such a sweep first ends the runs it still has, as their var
# directories go with WORK. A server needs a moment to go after its MTR is gone, and it
# writes until then, so WORK is removed once no process names a var directory in it.
: > "${WORK}/copies"
cleanup() {
  local RUNNING F WAITED=0
  RUNNING="$(jobs -p)"
  if [ -n "${RUNNING}" ]; then
    kill ${RUNNING} 2>/dev/null
    wait
    while [ "${WAITED}" -lt 100 ] && pgrep -f -- "${WORK}/[0-9]+/var/" > /dev/null; do
      sleep 0.1
      WAITED=$((WAITED + 1))
    done
  fi
  while read -r F; do rm -f "${F}"; done < "${WORK}/copies"
  rm -rf "${WORK}"
}
trap cleanup EXIT

# The port blocks, the copy of the testcase into a BASEDIR and the directories of an MTR
# run come from the helper, which claude_mtr_run.sh uses as well
HELPER="$(dirname "$(readlink -f "${0}")")/claude_mtr_helper.source"
if [ ! -r "${HELPER}" ]; then
  echo "Assert: ${HELPER} could not be read by this script. It is required."
  exit 1
fi
source "${HELPER}"
if ! mtr_port_setup; then
  echo "Assert: ${MTR_PORTDIR} is not a directory of this user"
  exit 1
fi

# gendirs.sh lists with a relative ls and reads REGEX_EXCLUDE from the current directory,
# so it has to run in /test.
# Every gendirs.sh mode is kept, so a sanitizer, Galera or feature build is listed
# as well as a plain one. A line is kept when it is a directory in /test.
( cd /test && ./gendirs.sh "${GENOPT}" 2>/dev/null ) | while read -r DIR; do
  [ -d "/test/${DIR}" ] && echo "${DIR}"
done > "${WORK}/blist"
if [ ! -s "${WORK}/blist" ]; then
  echo "Assert: gendirs.sh '${GENOPT}' returned no BASEDIRs"
  exit 1
fi

echo "Testcase   : ${TESTFILE}"
echo "MTR name   : ${MTRTEST}_XXXXXX, a name of its own in each BASEDIR"
echo "BASEDIRs   : $(grep -c '' "${WORK}/blist") (gendirs.sh '${GENOPT}')"
BCOUNT="$(grep -c '' "${WORK}/blist")"
[ "${JOBS}" -gt "${BCOUNT}" ] && JOBS="${BCOUNT}"
echo "Parallel   : ${JOBS}"
[ "${#MYSQLD_OPTS[@]}" -gt 0 ] && echo "Options    : ${MYSQLD_OPTS[*]}, from the first line of the testcase"
echo "Work dir   : ${WORK}, removed when the sweep ends"
echo

# One build. SLOT keeps the output files and the run directories of the builds apart.
run_one() {
  local LINE="$1" SLOT="$2"
  local MTRDIR=
  # A sweep that is stopped sends TERM here. timeout passes it on to MTR and to all that
  # MTR started, so the run ends with it.
  trap 'kill $(jobs -p) 2>/dev/null; wait; exit' TERM
  # The test directory is mariadb-test on newer MariaDB and mysql-test on older
  # MariaDB and on every MySQL build, so both names are checked.
  if [ -d "/test/${LINE}/mariadb-test" ]; then MTRDIR="/test/${LINE}/mariadb-test"
  elif [ -d "/test/${LINE}/mysql-test" ]; then MTRDIR="/test/${LINE}/mysql-test"
  else echo "SKIP ${LINE} (no mariadb-test nor mysql-test)"; return; fi
  # A basedir can carry an empty mariadb-test beside a full mysql-test, so the one
  # that holds ./mtr wins.
  if [ ! -x "${MTRDIR}/mtr" ] && [ -x "/test/${LINE}/mysql-test/mtr" ]; then
    MTRDIR="/test/${LINE}/mysql-test"
  fi

  # ./mtra exports the ASAN, UBSAN, MSAN and TSAN options and then calls ./mtr, so it
  # is used whenever it is there. A BASEDIR without it falls back to ./mtr.
  if [ ! -x "${MTRDIR}/mtr" ]; then
    echo "SKIP ${LINE} (no ./mtr - run ~/mariadb-qa/startup.sh in the BASEDIR)"; return
  fi
  local RUNNER=./mtr
  [ -x "${MTRDIR}/mtra" ] && RUNNER=./mtra

  # The testcase goes into the BASEDIR under a name of its own, with the files that MTR
  # reads beside it. They are listed in copies as well, for a sweep that is stopped
  if ! mtr_test_copy "${MTRDIR}" "${SUITE}" "${TESTFILE}" "${WORK}/copies"; then
    echo "SKIP ${LINE} (${MTR_TEST_ERROR})"; return
  fi
  # MTR gets a var directory of its own below WORK, so this run shares none with another
  # sweep, nor with an MTR run that uses the var directory in the BASEDIR. RUNDIR is the
  # directory in which ~/t, stack.sh and the version helper work on that var directory
  mtr_run_dir "${MTRDIR}" "${WORK}/${SLOT}"
  local VAR="${MTR_VAR_DIR}" RUNDIR="${MTR_RUN_DIR}"
  # The run claims a port block, and waits for one when all are taken. MTR and the servers
  # hold the claim for as long as one of them lives
  mtr_port_claim 1
  local OUT="${WORK}/out.${SLOT}.${LINE}"
  ( cd "${MTRDIR}" && exec timeout 900 "${RUNNER}" ${MTR_TEST_EXTRA} "${MYSQLD_OPTS[@]}" --port-base="$(mtr_port_base "${MTRDIR}")" --vardir="${VAR}" "${MTR_TEST_NAME}" ) > "${OUT}" 2>&1 &
  wait
  mtr_port_release
  rm -f "${MTR_TEST_FILES[@]}"

  # Verdict. A passing run is 'No' whatever the error log holds - a galera run always
  # logs a WSREP_WARNING at startup, and ~/t would report that as a UniqueID.
  local VERDICT='No'
  if ! grep -q 'Completed: All' "${OUT}"; then
    local STR= FAIL
    # ~/t exits 0 only when it produced a UniqueID, so the exit code is the gate here.
    if STR="$(cd "${RUNDIR}" && ~/t 2>/dev/null)"; then
      STR="$(echo "${STR}" | grep -vEi 'no error log|no core file found|no relevant strings were found|no parsable frames|please add a typed prefix rule|^Assert:|^WSREP_WARNING\|' | head -n1)"
    else
      STR=
    fi
    # A reverse gate fails on its --die or on the error it expects, which mysqltest
    # reports as "At line N: <text>".
    local LINENO_FAIL
    FAIL="$(grep -m1 -oE 'At line [0-9]+: .*' "${OUT}" | sed 's|^At line [0-9]*: ||')"
    LINENO_FAIL="$(grep -m1 -oE 'At line [0-9]+' "${OUT}" | grep -oE '[0-9]+')"
    # A crash carries a real UniqueID, and that is registrable with kb, so it is shown
    # in full. A die is not a UniqueID, so the cell stays a plain Yes, with the line it
    # failed on: a row that failed on a different line than the others never reached the
    # gate, so its Yes says nothing about the bug. A string from ~/t that is not a crash,
    # assert or sanitizer UniqueID comes from a server error log line, such as the error 2003
    # a replica logs when MTR stops its primary after the test failed. It is shown only when
    # the MTR output has no failing line
    if echo "${STR}" | grep -qE -e '^(ASSERT|ASAN|UBSAN|LSAN|TSAN|MSAN)[|]' -e '(^|[|])SIG[A-Z]+[|]'; then
      VERDICT="${STR}"
    elif echo "${FAIL}" | grep -q 'succeeded - should have failed'; then
      # The statement the gate expects to fail did not fail, so the bug is not present.
      VERDICT="No (gate did not trigger, line ${LINENO_FAIL})"
    elif [ -n "${FAIL}" ]; then
      VERDICT="Yes (line ${LINENO_FAIL})"
    elif [ -n "${STR}" ]; then
      VERDICT="${STR}"
    else
      VERDICT='TBD'
    fi
  fi

  # Matrix row, from the framework's own version helper.
  ( cd "${RUNDIR}"
    source "${HOME}/mariadb-qa/version_chk_helper.source" 2>/dev/null
    printf "%-3s %-6s %-4s %-7s %-41s %s\n" "${SVR}" "$(echo "${SERVER_VERSION}" | grep -o '[0-9]\+\.[0-9]\+')" "${BUILD_TYPE_SHORT}" "${BUILD_DATE_SHORT}" "${SOURCE_CODE_REV}" "${VERDICT}"
  ) | sed 's|[[:space:]]*$||' >> "${WORK}/matrix"
  # A real UniqueID (crash, assert, sanitizer) earns a representative stack in the report.
  # stack.sh reads it from the var directory of the first run that showed that UniqueID.
  # No other run is read again, so its directory goes at once, cores included.
  case "${VERDICT}" in
    'No'|'No ('*|'Yes'|'Yes ('*|'TBD') rm -rf "${WORK}/${SLOT}" ;;
    *) if mkdir "${WORK}/uid.$(echo "${VERDICT}" | md5sum | cut -d' ' -f1)" 2>/dev/null; then
         printf '%s\t%s\n' "${VERDICT}" "${RUNDIR}" >> "${WORK}/crash"
       else
         rm -rf "${WORK}/${SLOT}"
       fi ;;
  esac
  echo "DONE ${LINE} -> ${VERDICT}"
}

SLOT=0
while read -r LINE; do
  while [ "$(jobs -rp | grep -c '')" -ge "${JOBS}" ]; do sleep 1; done
  SLOT=$((SLOT + 1))
  run_one "${LINE}" "${SLOT}" &
done < "${WORK}/blist"
wait

# The report is Markdown, as the Jira Cloud editor reads pasted text as Markdown
{
  echo '-------------------- BUG REPORT (b-style) --------------------'
  echo '```sql'
  grep -v --binary-files=text '^$' "${TESTFILE}"
  echo -e '```\n'
  # stack.sh puts a stack between fences of its own. With no core it prints a plain INFO
  # line instead, which is not paste-ready, so a block is kept only when it has the
  # fences. bug_report.sh checks the same way.
  STACKS=
  if [ -s "${WORK}/crash" ]; then
    STACKS="$(sort -u -t"$(printf '\t')" -k1,1 "${WORK}/crash" | while IFS="$(printf '\t')" read -r SIG MTRD; do
      STACK="$(cd "${MTRD}" && bash "${HOME}/mariadb-qa/stack.sh" 2>/dev/null)"
      echo "${STACK}" | grep -q '^```$' && printf '%s\n\n' "${STACK}"
    done)"
  fi
  if [ -n "${STACKS}" ]; then
    echo -e 'Leads to:\n'
    echo "${STACKS}"
  fi
  if [ -z "${GENOPT}" ]; then
    echo '**Bug Detection Matrix**'
  else
    echo "**Bug Detection Matrix (${GENOPT^^})**"
  fi
  echo -e '\n```'
  printf "%-3s %-6s %-4s %-7s %-41s %s\n" "" "Rel" "o/d" "Build" "Commit" "Affected" | sed 's|[[:space:]]*$||'
  sort -V "${WORK}/matrix"
  echo '```'
} | tee "${REPORT}"

echo
echo "Bug report written to ${REPORT}"
