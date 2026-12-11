---
name: mtr_matrix_claude
description: Run one MTR testcase against every build that gendirs.sh lists and write a Bug Detection Matrix, using ~/mariadb-qa/claude/claude_mtr_matrix.sh. The build set comes from the gendirs.sh option - the plain CS/ES/MySQL builds, or SAN, MSAN, TSAN, VAL, GAL, MDEV, ALL. Sweeps run side by side, from any number of sessions, so start one at once. Use when a bug report or a fix needs the affected-version list, or when a testcase has to be run across all versions at once.
claude: please note - this skill exists in a public repo and should only be updated with specific written signoff by the updater. Keep skills/README.md (the skills index) in sync when any skill is added, renamed, removed, or its description changes.
---

# mtr_matrix_claude

`~/mariadb-qa/claude/claude_mtr_matrix.sh` copies one `.test` into every BASEDIR that `gendirs.sh` lists, runs it there in parallel, and prints a Bug Detection Matrix plus the testcase in `~/b` report form. The report also goes to `report.log` in the current directory.

It complements `/test/mtr_testrun.sh`: the test name may be suite-qualified, so a test in `suite/galera` or any other suite is reachable, and the builds run at the same time.

## Usage

```
~/mariadb-qa/claude/claude_mtr_matrix.sh {MTR testcase} [suite] [gendirs.sh option] [parallel jobs]
```

```
~/mariadb-qa/claude/claude_mtr_matrix.sh MDEV-12345.test                  # plain builds, main suite
~/mariadb-qa/claude/claude_mtr_matrix.sh MDEV-12345.test '' SAN           # UBASAN builds
~/mariadb-qa/claude/claude_mtr_matrix.sh MDEV-12345.test '' ALL           # everything gendirs.sh has
~/mariadb-qa/claude/claude_mtr_matrix.sh galera_ctas_partition.test galera '' 6
```

A main-suite test takes an empty suite, or `main`. Run it with no argument for the built-in usage text.

## The gendirs.sh option, which picks the build set

| Option | Build set |
|---|---|
| (empty) | CS, ES and MySQL builds, no sanitizer, no Galera |
| `SAN` | UBASAN builds |
| `MSAN` | MSAN builds |
| `TSAN` | TSAN builds |
| `VAL` | Valgrind builds |
| `GAL` | Galera builds |
| `M` or `MDEV` | MDEV feature builds |
| `ALL` | the default set plus the sanitizer, Galera and monty builds |

Run `cd /test && bash gendirs.sh <option>` first to see which builds an option covers. An option with no builds on this box makes the script assert, which is the expected answer.

Each BASEDIR is run through its own `./mtra`, which sets the ASAN, UBSAN, MSAN and TSAN options and then calls `./mtr`. A BASEDIR without `./mtra` falls back to `./mtr`. Both come from `~/st`.

A version sweep on the plain builds already gives the affected-version list. A sanitizer sweep changes the symptom, from a crash to a report, not the set of versions. Run `SAN` when the report needs a sanitizer stack.

## What the testcase has to be

- Reverse-gated: it fails while the bug is present and passes once the bug is fixed. Without that every row reads `No`. Ref the `mtr_testcase` skill.
- Named for the bug, for example `MDEV-12345.test`, so MTR selects one test only.
- A `.result` beside it is copied to the suite's `r/` directory, and a `.cnf` beside it is copied next to the testcase.
- `export WSREP_PROVIDER=<provider .so>` on its own line before a galera-suite run. An inline prefix wraps when pasted and is then a plain shell assignment the run does not inherit; the row comes back `No` off a `[ skipped ]  No wsrep provider library`.

## Reading the matrix

```
    Rel    o/d  Build   Commit                                    Affected
CS  12.3   opt  180826  add63991988734383c5e942de2a19c6c45f511f7  No
CS  13.1   dbg  180826  da18481158c81ca94689702073c3e04aad85a6a3  Yes (line 15)
```

- `No` - the test passed, so this build is not affected.
- `No (gate did not trigger, line N)` - the statement the gate expects to fail did not fail, so
  this build does not have the bug.
- `Yes (line N)` - the test failed on that line. A row that failed on a different line than the
  others never reached the gate, so its `Yes` says nothing about the bug; read that build by hand.
- A UniqueID, for example `SIGSEGV|...` - the run crashed or a sanitizer reported. The report then carries a stack for each distinct UniqueID, one per line item, from `stack.sh`.
- `TBD` - the run did not pass and left no failing line and no UniqueID to read. Check that build by hand. Its MTR output is `out.<slot>.<basedir>` in the work directory of the sweep, so copy it while the sweep runs.

The row layout is the framework's own, from `version_chk_helper.source`, the same as the `line` script in a BASEDIR. Paste the matrix into the bug report as it stands.

## Notes

- Sweeps can run at the same time, from any number of sessions, and beside an MTR run in a BASEDIR. Start a sweep at once: there is no other sweep to check for or to wait for.
- Each sweep has a work directory of its own, `/tmp/mtr_matrix_<10 digits>`, shown at the start as `Work dir`. It holds the MTR `var` directory of every BASEDIR and the MTR output of every BASEDIR. The `var` directory in a BASEDIR is not used.
- The work directory is removed when the sweep ends. A sweep that is stopped first ends the MTR runs it still has. A sweep that is killed with `-9` cannot do that: its MTR runs go on to their end and its work directory stays, so remove that directory by hand.
- The `var` directory of a run is removed as soon as its row is known, cores included. The first run of each UniqueID keeps it until the report is written, as `stack.sh` reads the stack from it.
- MySQL is the exception. Its MTR removes the `var` directory in the BASEDIR when it is given another one, so a sweep wipes an MTR run that uses that directory in a MySQL BASEDIR.
- Each MTR run gets a block of 30 ports of its own, from 5020 to 8979, under a lock that all sweeps share. So a sweep does not collide with another sweep, nor with another MTR run on the box. These ports are below the ones that the kernel gives to client connections, so no such connection can keep a server from starting. With all 132 blocks in use, a run waits for a free one. The lock files are in `/tmp/.mtr_matrix_ports.<uid>`: leave that directory in place.
- Default parallel jobs is 48, capped at the number of BASEDIRs. Lower it when the box is busy.
- Each run has a 900 second timeout per build.
- The testcase goes into each BASEDIR under a name of its own, made with mktemp, and is removed after the run, with the `.result`, `.cnf`, `.opt`, `-master.opt`, `-slave.opt` and `.combinations` files beside it, and any `.reject`.
- A first line `# Run with: ./mtr --mysqld=--<option> <test>` in the testcase gives each `--mysqld=` word on it to every MTR run, one word per option.
- For one run on one build, use `~/mariadb-qa/claude/claude_mtr_run.sh` from the test directory of that build. It shares the ports, the lock and the way the testcase is copied in.
- MySQL 8.0 and later have no `include/have_innodb.inc`, so that line of the copy is left empty there. With no `.result` they run with `--nocheck-testcases`.
