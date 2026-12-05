---
name: claude-basedir-fix-copy-setup
description: Copy a built MariaDB basedir from /test to /tmp and re-run ~/st to rebake path-baked helpers (start, anc, cl, test, kill, wipe, mtra, init_empty_port.sh, gencerts.sh), giving Claude its own standalone server for Claude Code based tests, evaluations, bug reproduction, and fix verification - without touching the canonical /test basedir. Drive the copy only via its standard baked helpers (~/st then ./anc / ./cl / ./test / ./mtr[a] / ./kill), never a hand-rolled mariadbd. This skill copies, it does not build. An MTR run does NOT need this - run it in the /test basedir with ~/mariadb-qa/claude/claude_mtr_run.sh, which gives MTR a test copy, a var directory and ports of its own. One MTR testcase on every build does not need it either - use mtr_matrix_claude.
claude: please note - this skill exists in a public repo and should only be updated with specific written signoff by the updater. Keep skills/README.md (the skills index) in sync when any skill is added, renamed, removed, or its description changes.
---

# claude-basedir-fix-copy-setup

Copies a BUILT MariaDB basedir from `/test` to `/tmp` and re-runs `~/st` to rebake its path-baked helpers, so Claude gets its own standalone server - for tests, evaluations, bug reproduction, and fix verification - without touching the canonical `/test` basedir. This skill copies an existing built basedir; it does not build.

## Related skills

- For BUILDING a durable basedir in `/test` (`ba`/`bas`/`bam`/`bat`), see `qa-build` instead.
- For building a light patched fix binary in `/tmp` and capturing `fix.diff`, see `build-fix-diff` instead.
- For the full multi-version fix-verification loop, see `verify-fix` instead.

## When you do NOT need this (MTR run)

An MTR run needs no copy and no `~/st`. Run it in the `/test` basedir with `~/mariadb-qa/claude/claude_mtr_run.sh`, from its test directory. The script copies the test in under a name of its own and removes it after the run, and gives MTR a var directory in `/tmp/mtr_run_<10 digits>` and ports of its own, so it needs no check that the basedir is free:

```
cd /test/<basedir>/mariadb-test && ~/mariadb-qa/claude/claude_mtr_run.sh <dir>/<testname>.test   # mysql-test on 10.6 / 10.11
```

It runs `./mtra` on a sanitiser build, else `./mtr`. `KEEP=1` keeps the var directory for `~/t`, `~/tt` and `~/stack`: the last two output lines give it and its `rm -rf` line. The `mtr_testcase` skill, under "Verify in place", has the rest. A matrix sweep (the `mtr_matrix_claude` skill) shares the ports and runs beside it.

Use this skill only when you need a standalone SERVER - `./anc` / `./start`, CLI probing, running an `in.sql` testcase, or an ad-hoc script.

## Inputs

- `<basedir>` - a directory under `/test/` (e.g. `MD100426-mariadb-13.0.1-linux-x86_64-dbg`, `UBASAN_EMD220426-mariadb-12.3.1-1-linux-x86_64-opt`, `MSAN_MD050526-...`, or a `qa-build` output such as `MDEV-14443_MD...`).

If not provided, ask the user.

## Procedure

1. Copy the basedir to `/tmp`:

   ```
   cp -r /test/<basedir> /tmp/<basedir>
   ```

2. Rebake path-baked helpers against the new `${PWD}`:

   ```
   cd /tmp/<basedir>
   ~/st
   ```

   `~/st` (=`~/mariadb-qa/startup.sh`) rewrites the per-basedir helpers (`start`, `stop`, `anc`, `wipe`, `cl`, `all`, `test`, `init`, `kill`, replication helpers, reducer wrappers, the `mariadb-test/mtra` wrapper) and copies `init_empty_port.sh` and `gencerts.sh` into the basedir. Every helper hard-codes the basedir's absolute path and a picked port/socket, so this rebake is what makes the `/tmp` copy usable. `~/st` resets the shell cwd to where it was launched - `cd` back into `/tmp/<basedir>` before the next step.

3. Drive the standalone server via its baked helpers (never a hand-rolled `mariadbd`):

   ```
   cd /tmp/<basedir>
   ./anc                # fresh datadir + start (./kill; rm socket.sock*; ./wipe; ./start)
   ./cl                 # connect as root (CLI)
   ./kill               # tear down when done
   ```

   The standard lifecycle helpers: `./start` / `./stop` / `./kill` / `./wipe`; `./anc` for a fresh server; `./all` for the full lifecycle ending at the CLI.

4. Run a testcase - two ways:

   CLI / pquery testcase - write the SQL to `in.sql`, then `./anc; ./test` (always `./anc` first, for a fresh datadir):

   ```
   cp <dir>/<testname>.sql /tmp/<basedir>/in.sql
   cd /tmp/<basedir>
   ./anc; ./test
   # client output -> /tmp/<basedir>/mysql.out ; server log -> /tmp/<basedir>/log/master.err
   ```

   MTR testcase (auto-detect test-dir - 10.6 / 10.11 use `mysql-test/`, 11.x+ use `mariadb-test/`):

   ```
   TESTDIR="mariadb-test"; [ ! -d "$TESTDIR" ] && TESTDIR="mysql-test"
   cd "$TESTDIR" && ~/mariadb-qa/claude/claude_mtr_run.sh <dir>/<testname>.test   # it runs ./mtra on sanitiser builds
   ```

5. Cleanup when done:

   ```
   cd /tmp/<basedir> && ./kill
   rm -rf /tmp/<basedir>
   ```

## Common uses

- Reproduce a bug on a specific build without disturbing the canonical basedir.
- Verify a fix - run the bug's testcase on an unpatched catalog build here (expected to FAIL) alongside a patched build from `build-fix-diff` (expected to PASS).
- Run an evaluation or feature test against a clean standalone server.
- Ad-hoc client / SQL probing.

## Version sweep

To run one MTR testcase on every build (e.g. an affected-version sweep), use the `mtr_matrix_claude` skill (`~/mariadb-qa/claude/claude_mtr_matrix.sh`). It needs no copy: it runs the `/test` builds at the same time, with its `var` directories in a work directory of its own and ports of its own. So start it at once, also while other sweeps or other MTR runs are active.

For a CLI testcase or a server run, copy each basedir to `/tmp` in turn, `~/st`, run, record, then `rm -rf` before the next. An MTR test on a build that `gendirs.sh` does not list needs no copy: run `claude_mtr_run.sh` in that build, as `verify-fix` does.

## Why /tmp

- Ephemeral; obvious cleanup boundary.
- Does not pollute the catalog the user navigates by `ls /test/` or `gendirs.sh`.
- Safe for arbitrary experiments - free of catalog conventions.

## Why `~/st` is required

Every per-basedir helper bakes the basedir's absolute path into `--basedir=`, `--datadir=`, `--socket=`, `--log-error=`, etc. The `/test/<basedir>` originals point at the source path, not the new `/tmp` path. Re-running `~/st` from `/tmp/<basedir>` is the single step that makes the copy standalone. Re-run it after ANY later rename or move of the copy.

## Disk-space considerations

- Heavy sanitiser basedirs (`UBASAN_*`, `MSAN_*`, `TSAN_*`) can be 1-3 GiB.
- `/tmp` on this host has the space, but only one or two copies at a time. Clean up between trials.

## Naming conventions to recognise

- `MD<DDMMYY>-mariadb-<x.y.z>-linux-x86_64-{dbg,opt}` - Community Server (CS) builds.
- `EMD<DDMMYY>-mariadb-<x.y.z>-<N>-linux-x86_64-{dbg,opt}` - Enterprise Server (ES) builds.
- `UBASAN_MD...`, `UBASAN_EMD...`, `MSAN_MD...`, `MSAN_EMD...`, `TSAN_MD...`, `TSAN_EMD...` - sanitiser variants (use `./mtra`).

## Notes

- An MTR run needs no copy - run it in `/test/<basedir>/mariadb-test` with `claude_mtr_run.sh`.
- `Address already in use` at server start in a plain `./mtr` run is a port clash, not a result of the test: a client connection held a port that MTR picked. `claude_mtr_run.sh` and a matrix sweep have ports of their own, below those of client connections, and do not get it.
- Drive the server only via baked helpers (`./anc` / `./cl` / `./test` / `./mtr[a]`); never hand-roll `./bin/mariadbd --socket=...` plus a guessed `./bin/mariadb -S ...`.
- Sanitiser basedirs (`UBASAN_*`, `MSAN_*`, `TSAN_*`) need `./mtra` (applies suppressions), not `./mtr`.
- Do not run experiments directly in `gendirs.sh`-listed basedirs; copy to `/tmp` first.
- This skill copies, it does not build; durable builds -> `qa-build`, light patched `/tmp` builds -> `build-fix-diff`.
