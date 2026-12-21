#!/bin/bash
# Created by Roel Van de Paar, MariaDB
# Run MTR in the test directory of a build, in place of ./mtr, with ports and a var
# directory of its own. So the run needs no copy of the build, and it runs beside any other
# MTR run. A testcase given as a file is copied into the build for the run.

SCRIPT_NAME="$(basename "${0}")"

if [ -z "${1}" ]; then
  echo
  echo "Expected usage, from the test directory of a build (mariadb-test or mysql-test):"
  echo "  ${SCRIPT_NAME} {MTR testcase file, and/or any MTR arguments}"
  echo "For example:"
  echo "  cd /test/{BASEDIR}/mariadb-test"
  echo "  ${SCRIPT_NAME} /path/to/MDEV-12345.test"
  echo "  ${SCRIPT_NAME} /path/to/MDEV-12345.test main.alias main.bool"
  echo "  ${SCRIPT_NAME} --parallel=4 --force main.alias main.bool main.cast main.ctype_latin1"
  echo "  SUITE=galera ${SCRIPT_NAME} /path/to/galera_ctas_partition.test"
  echo "  KEEP=1 ${SCRIPT_NAME} /path/to/MDEV-12345.test"
  echo
  echo "* Use it where you would use ./mtr or ./mtra. It runs ./mtra when the test directory"
  echo "  has it, else ./mtr, in the build itself, so no copy of the build is needed."
  echo "* The ASAN, UBSAN, MSAN and TSAN options are set as ./mtra sets them, so a build with"
  echo "  no ./mtra has them too."
  echo "* A testcase given as a file is copied into the build under a name of its own made"
  echo "  with mktemp, and the copy is removed after the run. It is a path to a .test file"
  echo "  that is not in this test directory. The files that MTR reads beside it are copied"
  echo "  as well: .result, .cnf, .opt, -master.opt, -slave.opt and .combinations."
  echo "* The copy goes to the main suite. With SUITE set to the name of another suite it"
  echo "  goes to that suite's t/ directory, or to the suite directory itself for a flat"
  echo "  suite such as maria or mariabackup."
  echo "* Every other argument goes to MTR as it is: an MTR option, or the name of a test of"
  echo "  the build such as main.alias."
  echo "* The run has a var directory of its own, in /tmp/mtr_run_<10 digits>. The var"
  echo "  directory in the BASEDIR is not used, so the cores and logs of an earlier run stay"
  echo "  there. MySQL is the exception: its MTR removes the var directory in the BASEDIR"
  echo "  when it is given another one."
  echo "* That directory is removed when the run ends. With KEEP=1 it stays, and the script"
  echo "  prints the directory in which ~/t, ~/tt and ~/stack work. Remove it when done."
  echo "* A run started from a terminal without KEEP=1 stays until the next such run in the"
  echo "  same test directory, as ./var does with ./mtr, so ~/tt in the test directory reads it."
  echo "* --record does not work on a testcase given as a file, and an MTR option that reads"
  echo "  from the terminal, such as --gdb, does not work at all."
  echo "* Each MTR worker has 30 ports of its own, from 5020 to 8979, under the lock that"
  echo "  claude_mtr_matrix.sh uses. So the run does not collide with a sweep, with another"
  echo "  run of this script, nor with another MTR run on this box. For more than one"
  echo "  worker, give the number as --parallel=N."
  echo "* The MTR output is shown as MTR prints it, and the exit code is that of MTR. On a"
  echo "  terminal, a line that starts with mysqltest:, which gives the reason a test fails,"
  echo "  is shown in red."
  echo "* A run that is stopped ends its MTR and its servers, and removes what it made."
  exit 1
elif [ ! -x ./mtr ]; then
  echo "Assert: there is no ./mtr in ${PWD}. Run this script from the test directory of a build."
  exit 1
fi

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

MTRDIR="${PWD}"
REALDIR="$(readlink -f "${MTRDIR}")"
# ./mtra exports the ASAN, UBSAN, MSAN and TSAN options and then calls ./mtr, so it is
# used whenever it is there
RUNNER=./mtr
[ -x ./mtra ] && RUNNER=./mtra
[ "${SUITE}" = main ] && SUITE=    # the main suite is the one that takes no suite name

# The options that ./mtra sets, so that a build with no ./mtra has them too. add_san_options
# in startup.sh writes them to ./mtra
export ASAN_OPTIONS="suppressions=${HOME}/mariadb-qa/ASAN.filter:quarantine_size_mb=512:atexit=0:detect_invalid_pointer_pairs=3:dump_instruction_bytes=1:abort_on_error=1:allocator_may_return_null=1:handle_segv=2"
export UBSAN_OPTIONS="suppressions=${HOME}/mariadb-qa/UBSAN.filter:print_stacktrace=1:report_error_type=1"
export TSAN_OPTIONS="suppressions=${HOME}/mariadb-qa/TSAN.filter:suppress_equal_stacks=1:history_size=7:second_deadlock_stack=1:verbosity=1:exitcode=0"
export MSAN_OPTIONS="abort_on_error=1:poison_in_dtor=0"

export DEBUGINFOD_URLS=     # Ubuntu sets this system-wide; llvm-symbolizer then stalls per SAN report

# The var directory of the run goes below WORK, a directory of its own with a random name.
# It is in /tmp whatever TMPDIR is, as a server does not start on a socket path of over 107
# characters. The name holds digits only: ~/t and the version helper read the build from
# the path they run in, and a random letter sequence such as MD or SAN would be read as
# part of it
WORK="/tmp/mtr_run_$("${HOME}/mariadb-qa/random" --digits 10)"
if ! mkdir -m 700 "${WORK}"; then
  echo "Assert: ${WORK} could not be created"
  exit 1
fi
# Every copy made in the build is listed in copies, and goes when the script ends. A server
# needs a moment to go after its MTR is gone, and it writes until then, so WORK is removed
# once no process names the var directory in it. WORK stays when a server lives on, as it
# does after --start-and-exit
: > "${WORK}/copies"
MTRPID=
SEDPID=
LAST_LINK=
cleanup() {
  local F WAITED=0
  trap '' INT TERM HUP
  while read -r F; do rm -f "${F}"; done < "${WORK}/copies"
  if [ "${KEEP}" = 1 ] && [ -d "${MTR_VAR_DIR}" ]; then
    echo "Kept for ~/t, ~/tt and ~/stack: ${MTR_RUN_DIR}"
    echo "Remove when done: rm -rf ${WORK}"
    return
  fi
  if [ -n "${LAST_LINK}" ] && [ -d "${MTR_VAR_DIR}" ]; then
    ln -sfn "${MTR_RUN_DIR}" "${LAST_LINK}"
    echo "Kept until the next run from a terminal in ${MTRDIR}, for ~/tt there: ${WORK}"
    return
  fi
  while [ "${WAITED}" -lt 100 ] && pgrep -f -- "${WORK}/var/" > /dev/null; do
    sleep 0.1
    WAITED=$((WAITED + 1))
  done
  if [ "${WAITED}" -eq 100 ]; then
    echo "Kept, as a process still uses it: ${WORK}"
    return
  fi
  rm -rf "${WORK}"
}
# A run that is stopped first ends its MTR, as the var directory goes with WORK. The script
# closes its end of the pipe to sed first, so that sed ends when MTR does
stop() {
  trap '' INT TERM HUP
  exec 4>&-
  [ -n "${MTRPID}" ] && kill "${MTRPID}" 2>/dev/null
  wait
  exit "$1"
}
trap cleanup EXIT
trap 'stop 130' INT
trap 'stop 143' TERM HUP

# An argument is a testcase to copy in when it is a path to a .test file outside this test
# directory. Anything else is for MTR. MTR starts WORKERS workers, and each one needs a
# port block
ARGS=()
EXTRA=()
COPIED=
RECORD=
WORKERS="${MTR_PARALLEL:-1}"
for ARG in "$@"; do
  case "${ARG}" in
    --parallel=*) WORKERS="${ARG#--parallel=}" ;;
    --par*|-par*)
      echo "Assert: give the number of MTR workers as --parallel=N"
      exit 1 ;;
    --record|-record) RECORD=1 ;;
    -*) ;;
    */*.test)
      FILE="$(readlink -f "${ARG}")"
      if [ ! -f "${FILE}" ] || [ ! -r "${FILE}" ]; then
        echo "Assert: ${ARG} could not be read by this script"
        exit 1
      fi
      case "${FILE}" in
        "${REALDIR}"/*) ;;
        *)
          if ! mtr_test_copy "${MTRDIR}" "${SUITE}" "${FILE}" "${WORK}/copies"; then
            echo "Assert: ${MTR_TEST_ERROR}"
            exit 1
          fi
          ARG="${MTR_TEST_NAME}"
          COPIED=1
          [ -n "${MTR_TEST_EXTRA}" ] && EXTRA=("${MTR_TEST_EXTRA}")
          ;;
      esac ;;
  esac
  ARGS+=("${ARG}")
done
# MTR would record the result beside the copy, and that goes with the copy
if [ -n "${RECORD}" ] && [ -n "${COPIED}" ]; then
  echo "Assert: --record does not work on a testcase given as a file. Put the testcase in the build, and give its name."
  exit 1
fi
# On auto MTR starts at most MTR_MAX_PARALLEL workers, 8 when that is not set
[ "${WORKERS}" = auto ] && WORKERS="${MTR_MAX_PARALLEL:-8}"
case "${WORKERS}" in ''|*[!0-9]*|0) WORKERS=1 ;; esac

mtr_run_dir "${MTRDIR}" "${WORK}"
# A run from a terminal without KEEP=1 stays as the last run of this test directory, for ~/tt
# there, and the run before it goes now, as ./mtr does with ./var
if [ "${KEEP}" != 1 ] && [ -t 1 ]; then
  LAST_LINK="/tmp/claude_mtr_run_last_$(id -u)/$(echo "${REALDIR}" | tr '/' '_')"
  mkdir -p -m 700 "${LAST_LINK%/*}"
  OLD="$(readlink "${LAST_LINK}")"
  OLD="${OLD%/*/*}"
  if [[ "${OLD}" =~ ^/tmp/mtr_run_[0-9]{10}$ ]] && ! pgrep -f -- "${OLD}/var/" > /dev/null; then
    rm -rf "${OLD}"
  fi
fi
if ! mtr_port_claim "${WORKERS}"; then
  echo "Assert: --parallel=${WORKERS} needs more port blocks than the $(( (MTR_PORT_LAST - MTR_PORT_FIRST) / 30 + 1 )) there are"
  exit 1
fi
# The output of MTR goes to fd 4. On a terminal that is a pipe to sed, which passes each line
# on as it comes, and shows each line that starts with mysqltest:, the reason a test fails, in
# red. sed ignores Ctrl+C, so it passes on what MTR prints as it stops. MTR gets the pipe on
# its output only: a server that lives on after MTR, as after --start-and-exit, would else
# keep it open
if [ -t 1 ]; then
  exec 4> >(trap '' INT; exec sed -u "s/^mysqltest:.*/"$'\e[31m'"&"$'\e[0m'"/")
  SEDPID=$!
else
  exec 4>&1
fi
# timeout sets no time limit here, as MTR has timeouts of its own. It puts MTR and all that
# MTR starts in a process group of their own, and passes a TERM on to all of them. The
# options of this script come last, so they win over the same ones in the arguments
timeout 0 "${RUNNER}" "${EXTRA[@]}" "${ARGS[@]}" --port-base="$(mtr_port_base "${MTRDIR}")" --vardir="${MTR_VAR_DIR}" >&4 4>&- &
MTRPID=$!
exec 4>&-
wait "${MTRPID}"
RC=$?
# sed ends when MTR closes the pipe. Waiting for it keeps the last MTR lines above what the
# script prints when it ends
[ -n "${SEDPID}" ] && wait "${SEDPID}"
exit "${RC}"
