---
name: verify-fix
description: End-to-end verification of a candidate fix for a MariaDB bug. Five-step loop - draft fix.diff, build the fix binary, run the bug's MTR test on it and on each affected version with no basedir copies (claude_mtr_run.sh, claude_mtr_matrix.sh), log PASS/FAIL in versions_affected.txt, then cleanup. Use when a fix needs full verification across all affected versions.
claude: please note - this skill exists in a public repo and should only be updated with specific written signoff by the updater. Keep skills/README.md (the skills index) in sync when any skill is added, renamed, removed, or its description changes.
---

# verify-fix

Five-step autonomous loop for verifying a bug's fix end-to-end. Orchestrates `build-fix-diff` (the patched `/tmp` fix build + `fix.diff`), `mtr_matrix_claude` (the sweep) and `claude_mtr_run.sh` (a run on one build).

## Related skills

This loop orchestrates these build and test tools - it does not replace them:

- `build-fix-diff` - Steps 1-3: the patched `/tmp` fix build + `fix.diff`, and the run on the fix build.
- `mtr_matrix_claude` - Step 4 in one call: the test on every unpatched catalog build at once, with no copy.
- `~/mariadb-qa/claude/claude_mtr_run.sh` - Steps 3 and 4: the test on one build, with no copy: the fix build, and a build that the sweep does not list.
- `qa-build` - for a durable `/test` fix build instead of a light `/tmp` one.

## Inputs

- `<bug-dir>` - the working dir for this bug (holds `fix.diff`, the MTR test, and `versions_affected.txt`).
- `<ver>` - source-tree version to patch (e.g. `13.0`).
- The candidate fix (source edits) - gather from conversation context or from an existing `<bug-dir>/fix.diff`.
- List of basedirs to sweep - derive at runtime from `gendirs.sh`: `cd /test && bash gendirs.sh | grep -E 'linux-x86_64-(opt|dbg)$'`, then narrow to the versions and prefixes the bug affects (must include ES `EMD`/`UBASAN_EMD` and any sanitiser build the bug needs). Per-build results land in `<bug-dir>/versions_affected.txt`.

If any are missing, ask the user.

## Procedure

### Step 1 - Draft `fix.diff`

If `<bug-dir>/fix.diff` does not already exist, run the `build-fix-diff` skill:

- `cp -r /test/<ver> /tmp/<ver>_fix_<tag>`
- edit the affected files in the /tmp copy
- `cd /tmp/<ver>_fix_<tag> && git diff > <bug-dir>/fix.diff`

### Step 2 - Build the fix binary (exactly ONE version)

Build only the version specified in `<ver>` - typically the newest CS major (e.g. `13.0`). Do not build all affected majors. One fix-build is sufficient to verify that the patch closes the bug; the same MTR test then sweeps across every catalog basedir in step 4 to prove the bug is present pre-fix on each.

This is the build step of `build-fix-diff`. Both the source-tree copy AND the output basedir live in `/tmp/` - never under `/test/` (that's the curated catalog). If Step 1 ran, the patched `/tmp/<ver>_fix_<tag>` copy already exists - build it directly. If you started from an existing `fix.diff` (Step 1 skipped), create the copy and apply the diff first:

- if not already present: `cp -r /test/<ver> /tmp/<ver>_fix_<tag> && cd /tmp/<ver>_fix_<tag> && git apply <bug-dir>/fix.diff`
- `cd /tmp/<ver>_fix_<tag> && ~/mariadb-qa/build_mdpsms_dbg.sh` (or the variant matching the affected basedir family - `_san` for UBASAN, `_msan` for MSAN, `_galera` for Galera)
- output: `/tmp/<PREFIX>-mariadb-<x.y.z>-linux-x86_64-<variant>`

### Step 3 - Verify on the fix build

The output basedir is already in `/tmp/`, so it's ready to use directly. Rebake helpers and run the MTR test:

```
cd /tmp/<PREFIX>-mariadb-<x.y.z>-linux-x86_64-<variant> && ~/st
# Auto-detect test-dir: 10.6 / 10.11 use mysql-test/, 11.x+ use mariadb-test/.
TESTDIR="mariadb-test"; [ ! -d "$TESTDIR" ] && TESTDIR="mysql-test"
cd "$TESTDIR" && ~/mariadb-qa/claude/claude_mtr_run.sh <bug-dir>/<testname>.test   # it runs ./mtra on sanitiser builds
```

Expected: PASS on the fix build (the test asserts the bug no longer fires).

### Step 4 - Re-verify on each affected catalog basedir

Run the test on every basedir flagged in the bug's sweep. Expected: FAIL (bug observed) on each unpatched build.

One call does this for every catalog build at once, with no copy: `cd <bug-dir> && ~/mariadb-qa/claude/claude_mtr_matrix.sh <testname>.test` (the `mtr_matrix_claude` skill; `SAN` and the other `gendirs.sh` options pick the build set). A sweep keeps its `var` directories in a work directory of its own and has ports of its own, so it runs beside other sweeps and other MTR runs: start it at once. `report.log` then has one row for each build.

For a build that `gendirs.sh` does not list, run the test in that build itself, with no copy (`mysql-test` on 10.6 / 10.11):

```
cd /test/<affected-basedir>/mariadb-test && ~/mariadb-qa/claude/claude_mtr_run.sh <bug-dir>/<testname>.test
# record PASS/FAIL
```

Log results in `<bug-dir>/versions_affected.txt`. Columns typically: MTR | Verdict | full basedir name | one-line marker. Use full version strings, not parenthetical shorthand.

### Step 5 - Cleanup

KEEP the patched source tree and the patched binary basedir. Remove only the genuinely disposable pieces:

```
# KEEP: /tmp/<ver>_fix_<tag>                                     # source tree - git-diff it
# KEEP: /tmp/<PREFIX>-mariadb-<x.y.z>-linux-x86_64-<variant>     # patched binary basedir
rm -rf /tmp/<ver>_fix_<tag>_<variant>                           # build-script internal copy (disposable)
```

Run the `rm -rf` line of each `KEEP=1` run, if you kept one.

Tear down any running server instances (`./kill`). Keep the patched source tree and binary basedir while the fix is still in progress. Remove them once the work is done, even when a shell or an editor sits in one.

## Variant selection

Match the build variant to the affected basedir family:

| Affected basedir prefix | Build variant |
|---|---|
| `MD...`, `EMD...` (no sanitiser) | `dbg` or `opt` |
| `UBASAN_MD...`, `UBASAN_EMD...` | `dbg_san` or `opt_san` |
| `TSAN_MD...`, `TSAN_EMD...` | `USE_TSAN=1 dbg_san` or `USE_TSAN=1 opt_san` |
| `MSAN_MD...`, `MSAN_EMD...` | `dbg_msan` or `opt_msan` |
| any `*galera*` | `dbg_galera` or `opt_galera` |

The cheapest verification is usually a `dbg` build - that's what catches the bug most clearly. Sanitiser builds are needed only when the bug was discovered via UBASAN/MSAN or when it requires sanitiser visibility (leaks, OOB reads).

## Default - do not re-ask

Routine fix-verification is in-scope. Do not end a turn asking "should I build the fix?" - start the loop, surface results, flag only genuine judgment calls (fix scope, cross-version implications).

## Reporting at end-of-turn

Status icons per `~/mariadb-qa/skills/_shared/tickbox_icons.md`.

- Per-version PASS/FAIL summary (mirroring `versions_affected.txt`).
- Path to `<bug-dir>/fix.diff`.

## Notes

- Verification must cover ES + CS builds (ES = `EMD`/`UBASAN_EMD` prefix).
- Sanitiser builds need `./mtra` (applies suppressions); plain `./mtr` for non-sanitiser.
- Per-version results go in `versions_affected.txt`, not the report body; use full version strings, no parenthetical shorthand.
