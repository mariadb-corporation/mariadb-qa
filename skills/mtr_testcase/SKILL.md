---
name: mtr_testcase
description: Craft and verify a MariaDB MTR (.test) testcase from a CLI/pquery testcase - engine guards (InnoDB/partition/RocksDB/Spider), Mroonga/replication setup, default-engine differences, --error coverage, server options, reverse-gating with --die, and run-in-place verification. Use any time a repro must run under mariadb-test-run.pl - a crash, an assert, a sanitizer report, a wrong result, a missing or wrong error - including when building the MTR block of a bug report.
claude: please note - this skill exists in a public repo and should only be updated with specific written signoff by the updater. Keep skills/README.md (the skills index) in sync when any skill is added, renamed, removed, or its description changes.
---

# mtr_testcase

Turn a CLI/pquery testcase into a `.test` that reproduces the SAME failure under `mariadb-test-run.pl`, then verify it in place. The `/test/<basedir>/mariadb-test` trees are STANDARD MariaDB test trees - use the standard mechanisms below. Never a `.opt`, `-master.opt` or `.cnf` file, unless `--mysqld=` cannot do it (see "other server opts").

## Default engine - the #1 gotcha

The standalone CLI defaults to **InnoDB**; the MTR **main** suite does NOT (it runs with a leaner default and InnoDB/partition gated). So a CLI testcase that "just works" can do nothing under MTR.

- **Test whether the engine is load-bearing first.** Re-run the repro on the default engine (drop any explicit `ENGINE=InnoDB`). If it still fires, InnoDB is NOT required - keep the table `ENGINE`-less and the `.test` needs NO `have_innodb.inc`, and InnoDB is NOT a component on the ticket.
- If the bug is genuinely InnoDB-specific, keep `ENGINE=InnoDB` AND add `--source include/have_innodb.inc` AND set `Storage Engine - InnoDB` as a component.
- `ENGINE=` must precede a `PARTITION BY` clause (`... ENGINE=InnoDB WITH SYSTEM VERSIONING PARTITION BY ...`); `ENGINE` after `PARTITION BY` is `ER_PARSE_ERROR`.

## Engine / feature guards (one per line, at the top)

Require a guard ONLY when that engine/feature is load-bearing; reflect a load-bearing engine in the ticket components.

| Need | Guard | Notes |
|---|---|---|
| InnoDB | `--source include/have_innodb.inc` | see default-engine note above |
| Partitioning | `--source include/have_partition.inc` | main suite skips partition by default |
| RocksDB | `--source include/have_rocksdb.inc` | also self-`INSTALL SONAME 'ha_rocksdb'` if the testcase installs it |
| Spider | `--source include/have_spider.inc` | Spider needs its own init; consider the `spider` suite |
| Mroonga | **none exists** | there is NO `have_mroonga.inc`; just use `INSTALL SONAME 'ha_mroonga';` in the testcase (the `.so` is present in QA builds; the bug needs it installed) |
| log-bin / binlog | `--source include/have_log_bin.inc` | the STANDARD way to get a binlog - MTR starts the server with `--log-bin` for you. Do NOT use a `-master.opt --log-bin`. A `# mysqld options required for replay: --log_bin` header maps to this include |
| sequences | `--source include/have_sequence.inc` | |
| binlog format | `--source include/have_binlog_format_row.inc` (or `_statement` / `_mixed`) | when the bug is format-specific |
| other server opts | inline `SET` / `SET GLOBAL` (dynamic vars; preferred), else `--mysqld=--<opt>` on the mtr run line, named on the first line of the test: `# Run with: ./mtr --mysqld=--<opt> <test>` | prefer a `have_*.inc` include when one exists. A developer copies the testcase block alone, so the option must show at its top. Never a `.opt`, `-master.opt` or `.cnf` file, unless `--mysqld=` cannot do it; the first line then names that file and what it holds. Give `claude_mtr_run.sh` the same `--mysqld=` option; `claude_mtr_matrix.sh` reads it from the first line |

NEVER add `--source include/not_embedded.inc`. It is not needed - drop it always (even for `INSTALL SONAME` / plugin / connect-using-auth-plugin tests).

If a `have_log_bin.inc` testcase does NOT reproduce, add (these reset the gtid table that otherwise interferes):

```
ALTER TABLE mysql.gtid_slave_pos ENGINE=InnoDB;
ALTER TABLE mysql.gtid_slave_pos DROP PRIMARY KEY;
```

WSREP/Galera: the galera suites auto-detect the provider; `common.pm` searches `$::bindir/lib/` first. Use the `galera`/`wsrep` suites, not main.

## Replication

A replication bug (trial shows `MASTER_EXTRA`/`SLAVE_EXTRA`/`REPL_EXTRA`, or needs `--log-bin` + a replica) uses `--source include/master-slave.inc` (or `rpl_init.inc`) and runs `--connection master` / `--connection slave`. For a binlog-only bug (no replica needed) a single server with `--source include/have_log_bin.inc` suffices.

## sql_mode and expected errors

- `--sql_mode=` header -> inline `SET sql_mode='';` (tcp converts it). Strict mode rejects loose data (`'' `/`'a'` into INT); set `sql_mode=''` when the reduced testcase relies on it.
- Gate each statement that LEGITIMATELY errors with a SPECIFIC `--error <ER_NAME|errno>` on the line ABOVE it (e.g. `--error ER_PARSE_ERROR`), so MTR does not abort before the triggering statement. A statement that only WARNS (very common under `SET sql_mode=''`) needs NO gate at all - do not gate warnings. **Do NOT use `--disable_abort_on_error`** - it is a blunt instrument that hides which statements error and reads as sloppy; determine each statement's actual result during reduction (run it, read the `--error`/warning) and gate precisely. (`--disable_abort_on_error` only as an absolute last resort for a still-noisy reduced testcase, and then note why. The one planned use is the crash gate under Form, around the single statement that crashes.) Each `--error <X>` also documents the expected error for the dev.
- `--write_file` and other directives must be hoisted ABOVE any `if(){}` - a `--write_file` inside a false `if` leaks its body as SQL (`ER_PARSE_ERROR`).

## Form

- ONE SQL statement per line (mariadb-test-run.pl, pquery, and reducer all assume this).
- **The test is ALWAYS a REVERSE GATE**: it FAILS while the bug is live and PASSES once fixed. Do NOT `--record` buggy output; do NOT add a `.result` that bakes in the wrong behaviour. For a CRASH/assert/SAN bug the gate is the server dying (`Lost connection`) and needs nothing else.
- **A crash can also get a plain verdict line.** Wrap the one statement that crashes, and `--die` on error 2013, the lost connection. This form also passes when a correct server refuses the statement with an error, so the gate does not need to know which error a fixed server gives:

```
--disable_abort_on_error
ALTER TABLE t1 CONVERT TABLE v2 TO PARTITION p1 VALUES LESS THAN (20);
--enable_abort_on_error
if ($mysql_errno == 2013)
{
  --die The server crashed on ALTER TABLE ... CONVERT TABLE of a view into a partition
}
```

- **Every other reverse gate ends in `--die`, with the defect written out in plain words.** For a missing error, a wrong error, or a wrong result, do not leave the verdict to mysqltest's own message. `--error <ER_NAME>` alone reports "query 'SELECT ...' succeeded - should have failed with error ER_X (1055)", which states the mechanics and leaves the reader to work out the bug. Allow both outcomes, then decide and `--die`:

```
--error 0,ER_WRONG_FIELD_WITH_GROUP
SELECT a, MIN(b) FROM t GROUP BY a ORDER BY c, a;
if (!$mysql_errno)
{
  --die ONLY_FULL_GROUP_BY accepted an ORDER BY column that is not in GROUP BY
}
```

  The failure then reads `mysqltest: At line 9: ONLY_FULL_GROUP_BY accepted an ORDER BY column that is not in GROUP BY`. `$mysql_errno` holds the last statement's error number, 0 on success, so no backtick capture is involved. For a wrong result, capture with `query_get_value(SELECT ..., <col_or_alias>, 1)` and `--die` on the wrong value. Write the `--die` text as one plain sentence naming what went wrong, never a code reference or an error number. Start it with plain words, never with an SQL keyword: `CREATE TABLE AS SELECT on a partitioned table was not replicated` reads as an SQL statement rather than as the verdict, while `The new partitioned table exists on node 1 but not on node 2. It was not replicated to the cluster.` reads as the finding. A crash gate needs none of this: the server dies and the failure is self-evident.
- Use the simplest form that shows the bug, in this order:
  1. Plain SQL, with the mysqltest commands it needs, such as `--error`, `connect`, `send` and `reap`, `--write_file`, `--remove_file`, and `--exec` of a client tool such as `$MYSQL_BINLOG`. `LOAD_FILE()` and `SELECT ... INTO DUMPFILE` read and write binary bytes.
  2. `DEBUG_SYNC`, when plain SQL cannot show the bug, such as a race that needs a thread held at one point. Add `--source include/have_debug_sync.inc`, and end the test with `SET DEBUG_SYNC='RESET';`, as a signal left set fails MTR's internal check of the test case. A `debug_dbug` keyword for an error path goes here too, with `--source include/have_debug.inc`. Both skip on an optimized build.
  3. Other code written for the test, such as a `--perl` block or a Python, C or C++ program that `--exec` runs, only when 1 and 2 cannot show the bug, such as for a change to a few bytes in a data file while the server is down.

  A testcase outside MTR, such as a short script or a small C program, only when MTR cannot reproduce the bug, or when MTR would be very cumbersome. Keep it short and simple.
- Functional (non-crash) feature pre-tests use the plain `test` db and UPPERCASE SQL.
- CLI vs MTR: if the exact SQL runs in both, note "CLI/MTR compatible" (one block). If MTR needs guards/directives the CLI lacks, present two blocks (CLI Testcase / MTR Testcase).

## Scaffold templates

Start from these and uncomment only what the repro needs (each `--source` / `SET` is load-bearing-or-cut; verify the UniqueID after enabling/disabling each).

**Generic crash/assert** - candidate guards/prep to try:

```
#--source include/have_innodb.inc
#--source include/have_sequence.inc
#--source include/have_binlog_format_row.inc
#--source include/have_log_bin.inc
#--source include/have_partition.inc
#ALTER TABLE mysql.gtid_slave_pos ENGINE=InnoDB;   # use when have_log_bin is on and the testcase does not reproduce
#ALTER TABLE mysql.gtid_slave_pos DROP PRIMARY KEY;
#SET sql_mode='';
<testcase_code>
```

**Replication** (master-slave) - the standard rpl harness:

```
#--source include/have_binlog_format_row.inc
#--source include/have_binlog_format_statement.inc
#--source include/have_binlog_format_mixed.inc
#--source include/have_log_bin.inc
#--source include/have_sequence.inc
#--source include/have_partition.inc
--source include/have_innodb.inc
--source include/master-slave.inc
ALTER TABLE mysql.gtid_slave_pos ENGINE=InnoDB;
ALTER TABLE mysql.gtid_slave_pos DROP PRIMARY KEY;
SET GLOBAL binlog_direct_non_transactional_updates=OFF;
SET default_storage_engine=InnoDB;
--connection slave
STOP SLAVE;
#SET GLOBAL slave_run_triggers_for_rbr=LOGGING;
#SET GLOBAL slave_parallel_mode=aggressive;
#SET GLOBAL gtid_strict_mode=1;
SET GLOBAL slave_parallel_threads=10;
START SLAVE;
SELECT SLEEP(2);
--connection master
#SET GLOBAL gtid_strict_mode=1;
#SET GLOBAL log_bin_trust_function_creators=1;
#SET sql_mode='';
<testcase_code>
--sync_slave_with_master
DROP TABLE t1,t2;
--source include/rpl_end.inc
```

## Verify in place (mandatory)

Run the test in the reproducing basedir itself, with `~/mariadb-qa/claude/claude_mtr_run.sh` from its test directory - no `/tmp` copy, and no check that the basedir is free. The script copies the test into the build under a name of its own, with the `.result`, `.cnf`, `.opt`, `-master.opt`, `-slave.opt` and `.combinations` files beside it, and removes the copy after the run. It gives MTR a var directory of its own in `/tmp/mtr_run_<10 digits>`, and ports of its own (5020 to 8979, under the lock of the matrix tool), so it runs beside other sessions, matrix sweeps and a hand-run `./mtr`. It runs `./mtra` when the test directory has it, so a SAN build gets the SAN suppressions, else `./mtr`, and it exits with the exit code of MTR. Run it with no argument for the full text.

```bash
cd /test/<basedir>/mariadb-test      # or /test/<basedir>/mysql-test on older versions
KEEP=1 ~/mariadb-qa/claude/claude_mtr_run.sh /path/to/<name>.test
```

- The copy goes to the MAIN suite, where the tester runs it; a master-slave.inc test runs fine from there. `SUITE=<suite>` in front of the call puts it in another suite, for a test that runs only there, such as a galera test.
- `KEEP=1` keeps the var directory. The last two output lines give the directory in which `~/t`, `~/tt` and `~/stack` work, and the `rm -rf` line to run when done. Without `KEEP=1` the directory goes at the end of the run.
- Every other argument goes to MTR as it is: an option, or the name of a test of the build.
- `--record` does not work on a test given as a file, nor does an option that reads from the terminal, such as `--gdb`. MTR refuses `--mem` beside the var directory of the script.

NEVER put a backtick in a test you output. The cause is SOLELY the Claude Code TUI: it renders a backtick span as colored inline code and does not display the literal backtick characters, so they are absent from what the TUI shows and therefore from the test the tester ends up with. The test then has a let-capture line with no backticks, so the query is not executed, the variable holds a truthy literal string, every if (!$var) gate is skipped, and the test PASSES while proving nothing. This has silently defeated a reverse-gate more than once. Never use a backtick-captured let. Two shapes carry no backtick at all, so the TUI cannot strip them: for an error the server should give, --error 0,<ER_NAME> on the statement then if (!$mysql_errno) { --die <plain sentence> }, because mysqltest sets $mysql_errno itself; for a value, query_get_value(SELECT ..., <col_or_alias>, 1) then --die on the wrong value. Prefer either over anything that captures. Grep the file for a backtick and remove any before shipping.

Confirm it reproduces (server crash / `Lost connection` for a crash bug; the expected `--error` for an error bug) and that `~/tt`, run in the directory that the `KEEP=1` run printed, reports the SAME UniqueID as the original. Ship the EXACT file you verified (verify-as-shipped), and run the `rm -rf` line when done.

## Common failure signatures and fixes

- `running with the --skip-partition option` -> add `have_partition.inc`.
- `Unknown storage engine 'InnoDB'` -> add `have_innodb.inc`.
- `Could not open 'include/have_X.inc'` -> that include does not exist (e.g. Mroonga); drop the guard line and load the engine via `INSTALL SONAME`.
- Test "passes" with `--disable_abort_on_error` but should crash -> a required statement silently errored (wrong engine, missing table, strict sql_mode); check the per-statement output.
- `Failed to start mysqld.1` with `Can't start server: Bind on TCP/IP port` and `Address already in use`, in a run without the script -> a port clash, not a result of the test. A client connection held a port that MTR picked, and MTR's own port check does not see that. Run it again with `claude_mtr_run.sh`, whose ports are below those that client connections get.

## Related

- `~/mariadb-qa/skills/_shared/jira_markup.md` - Jira wiki markup for the CLI/MTR blocks when they go into a bug report.
- `claude-basedir-fix-copy-setup` - a standalone server of your own in a `/tmp` copy, for `./anc`, `./cl` and `./test`. An MTR verification needs no copy.
- `mtr_matrix_claude` - run the verified test on every build at once, for the affected-version list. Sweeps run side by side, and beside a run of `claude_mtr_run.sh` or an MTR run in a basedir.
