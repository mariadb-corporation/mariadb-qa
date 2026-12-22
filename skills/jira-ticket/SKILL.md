---
name: jira-ticket
description: Turn a reduced pquery trial under /data/<workdir>/<trial> into a filed public MariaDB bug. Pick the most-reduced testcase, hand-reduce it further and prettify with ~/tcp against the version where it reproduces, dedup-check EARLY against Jira (and present a decision menu if a duplicate is found), generate the bug report via ~/b (and ~/bs / ~/br as warranted), splice any SAN stacks and Setup into the body, build and verify an MTR testcase (CLI/MTR compatible note, or dual CLI+MTR blocks), derive Affects+Fix versions / components / labels / priority, write a paste-ready overview to log_jira_ticket.txt for approval, file the MDEV ticket via ~/jira, then register it (eb testcase + kb/kba UniqueIDs) and clean matching workdirs (ca). Public generic crash / assert / UB / ASAN / wrong-result bugs only. Started without a trial dir or other pointer to one bug? Ask which bug, and never go looking for one. A proposed fix is optional; when one is made, it is proven by the four original/fixed/diff/base gates on a patched build and posted as a comment right after the create.
claude: please note - this skill exists in a public repo and should only be updated with specific written signoff by the updater. Keep skills/README.md (the skills index) in sync when any skill is added, renamed, removed, or its description changes.
---

# jira-ticket

Files one public MariaDB server bug (project MDEV) from a reduced pquery trial. AI-driven: the reduction, dedup judgement, title synthesis, field inference, and SAN merge all need reasoning, not a fixed script.

## First - which bug?

**Pointed at a bug? Start. Not pointed at one? Ask, and stop there.** When the skill starts with no trial dir, no ticket key and no other pointer to one specific bug, the whole procedure below is on hold. Ask one short plain question - which bug should be filed, and where is it - and wait for the answer.

Do NOT go looking, in any form: no listing of `/data`, no reading `results.list`, no scan for reduced testcases, no Jira search, no picking a bug out of earlier session work. Loading this skill, alone or beside another bug skill, is not an instruction to start. The user knows which bug they want filed, and a search picks the wrong one while spending tokens.

## Inputs

- `<trial-dir>` - a pquery trial dir, e.g. `/data/someworkdir/sometrial`.
- Or any other pointer to the work: a handoff file, a finding directory, an error log, a testcase.

## Pre-flight - Jira login

Steps 3, 7, and 9 use Jira (https://mariadb.atlassian.net) with an Atlassian API token and the email of the account. `~/jira --login` stores them in `~/.config/mariadb-qa/jira.pat` and `~/.config/mariadb-qa/jira.email`; `$JIRA_PAT` and `$JIRA_EMAIL` come first. Jira takes a wrong token for an anonymous user, who sees no ticket, so a search with it finds nothing. Check the login before starting:

```bash
~/jira --whoami || echo "NO JIRA LOGIN"
```

If there is no working login, STOP and tell the user how to get one: at https://id.atlassian.com/manage-profile/security/api-tokens, click Create API token (pick a name and an expiry), copy the token (shown once), then run `~/jira --login` in a terminal and give it the email and the token.

Each `curl` below logs in with the same two values, kept out of the process list:

```bash
AUTH="user = \"$(< ~/.config/mariadb-qa/jira.email):$(< ~/.config/mariadb-qa/jira.pat)\""
curl -sS -K <(echo "$AUTH") -H 'Accept: application/json' 'https://mariadb.atlassian.net/rest/api/2/myself' | jq -r .displayName
```

## Hard rules (read first)

- NEVER submit before explicit user approval of `log_jira_ticket.txt` (step 8).
- **Run MTR through `~/mariadb-qa/claude/claude_mtr_run.sh`, never a plain `./mtr` in a `/test` basedir.** A plain run drops and recreates `mariadb-test/var/` in the basedir it runs in, so it destroys the cores and error logs an earlier run left there, the ones this report is built from included. The script runs in the build with a var directory, ports and a test copy of its own, so no `/tmp` copy is needed - see step 6.
- **Never hand-roll. Use the framework tool for every step.** This skill is a sequence of framework tool calls, not a place to write new tooling. Concretely: the repro cycle is `./all_no_cl` + `./test` + `~/t` (and `./multirun_loop` when a loop is needed) - no wrapper, driver, or batch script around them, and no reading the error log as a stand-in for a UniqueID; the stack is `~/stack` (it also runs inside `mariadb-test`/`mysql-test` dirs); the report body is `~/b` (`~/bs`/`~/br`/`~/bm`/`~/bt`); the prettified testcase is `~/tcp`; the UniqueID and dedup URLs are `~/t`/`~/tt`; filing, commenting, linking and version edits are `~/jira`. Take each tool's output as emitted: never trim, re-indent, re-title, retype, or reassemble a stack or report block by hand, and never reconstruct one from memory. If a step seems to need something the tools do not provide, say so and ask - do not build it. There is NO exception for the sanitizer block: `~/stack` emits the assert block plus exactly ONE stack, each in its own code block, with the version banner as its title. **A *SAN or Valgrind report wins over the core backtrace** - on a sanitizer build you get the sanitizer block and no gdb output, because that backtrace usually shows only the abort path and not the offending code. Never post two stacks for one bug. So never hand-assemble a stack or a sanitizer block out of `log/master.err`, and never build a title line yourself from `~/myver`. `~/stack` needs no core for the sanitizer block - a UBSAN runtime error that does not abort is still emitted. It covers UBSAN, ASAN, MSAN, TSAN and Valgrind. Version coverage goes in the Affects and Affects ES fields (step 7). The body carries no Bug Detection Matrix, no version list and no build count such as "all 21 builds, debug and optimized": those builds are local, so a count tells the reader nothing. Run the matrix anyway. It fills the version fields, and it stays in the trial dir as evidence. A comment on a ticket somebody else filed names the versions in one sentence (step 3).
- **A CLOSED ticket is NEVER reopened.** If a closed/fixed bug still reproduces - an incomplete fix, a missed variant, a regression - that is a NEW bug: file it in the standard format (full `~/b` body, testcase, stacks, matrix, derived fields) and link it to the old one as `Relates` (step 10). Do NOT comment asking for a reopen, do NOT add Affects/Fix versions to the closed ticket, and do NOT treat "the fix is incomplete" as a reason to keep the discussion on the old ticket. Reference the old key in the new ticket's description AND create the actual Jira issue link - both are required, the description mention alone is not enough: `~/jira --link MDEV-<new> --relates MDEV-<closed>` (step 10), verified afterwards via `GET /issue/MDEV-<new>?fields=issuelinks`. Commenting on the closed ticket is only for a pure cross-reference once the new key exists.
- Dedup EARLY (step 3, before `~/b`/MTR), because it decides WHICH deliverable you build - a new ticket, or a comment plus a version-field edit on the existing one. It does not decide WHETHER you build one. A duplicate still needs the reduced testcase, the verified MTR and the matrix, because the comment and the Affects edit are both read off them.
- **Do the whole job before you present, on every disposition.** ONE approval gate, not three. Never present a bare decision menu and wait, then draft the comment after the answer, then plan the version edit after that - each round trip costs the user real time. By the time you present, the reduction is done, the MTR is verified, the matrix is swept, the comment text is drafted verbatim, and the version-edit command is written out. The user then answers once and everything executes. Stop early ONLY at a real fork you cannot resolve, and say in one line what you would do by default.
- Dedup uses `~/tt`'s emitted Search URLs **verbatim**: extract the `?jql=` from `tt`'s actual output and run that exact string. NEVER hand-build, re-frame, re-quote, or add/drop terms - `tt` owns frame selection and exact-phrase quoting; improvising the query is a defect. Run `~/tt` in the SAME basedir whose stack you will report (UniqueID frames are build-dependent). This no-improvisation rule applies to every framework tool: use its real output, do not reconstruct it from memory.
- **Follow the procedure; do not curate it.** The block order, the block set and the wording are already decided here. Do not decide which blocks are "worth" including, do not drop a block because the ticket already has something similar, and do not explain your reasoning for including or omitting one. Never write a passage like "notes on what I chose to include and why" - that is not a deliverable, it costs tokens, and it replaces the procedure with a judgement call. If the procedure genuinely does not cover the case, say so in one line and ask.
- **The tools print markdown, the text you write is wiki markup.** `~/b`, `~/stack`, `~/tt`, `~/myver` and the matrix scripts print a testcase as a ` ```sql ` block, and output as a bold title line, `**<title>**`, above a ` ``` ` block, as the Jira editor reads pasted text as markdown. Leave these blocks as they are: `~/jira` turns each one into a `{code:sql}` or `{noformat:title=<title>}` block when it posts. The rest of a body or comment is wiki markup, see `~/mariadb-qa/skills/_shared/jira_markup.md`.
- **NEVER use a Jira `||` header table anywhere in a body or a comment.** Not for versions, not for results, not for an optimizer-switch comparison, not for anything. Every tabular block is a `{noformat:title=<name>}` block with space-aligned columns, in the layout that `~/b` prints. A `||` table is the single clearest tell that a block was hand-written instead of taken from a tool.
- **NEVER paste CLI output, MTR output or an error-log line in a bare `{noformat}` block.** Every such block carries the version banner of the build it came from: `{noformat:title=<CS/ES> <version> <full sha> (<build type>, <compiler>) Build <DD/MM/YYYY>}`. `~/stack`, `~/b` and `~/tt` already print that banner as the title of their block, so take the block from the tool output. For a run the tools did not produce, read the banner in that basedir with `source ~/mariadb-qa/version_chk_helper.source` and build the title from `${SVR} ${SERVER_VERSION} ${SOURCE_CODE_REV}${BUILD_TYPE} ${BUILD_DATE}`. A renamed basedir breaks that parse, so check the title before the block goes in. Without the banner the reader cannot tell which build produced the output.
- **Never invent a matrix row, a flavour tag, or a version.** Every row states a build that was actually run, and its cells come from that build: the vendor tag and build date from the basedir name, the commit from `~/myver`, the observation from the run. No row for a build you did not run, no rounded or guessed version, no flavour you did not test. If a build is missing from the matrix, run it or leave it out - never fill the gap.
- **`~/b` is not core-only, and the matrix is run for every bug class.** Plain `b` looks for crashes and asserts in the error logs as well as for core files. `bs`/`bm`/`bt`/`bv` take a search string as their argument, so a sanitizer or Valgrind text works. `bug_report.sh` itself honours `export TEXT='<string>'` for any other error-log text. Try these before deciding the tool does not fit - see "When `~/b` cannot run" below. Never fall back to prose or a `||` table.
- **`Please also test any fixes with this testcase.` belongs to a comment on a PRE-EXISTING bug, and nowhere else.** It goes at the end of a comment that adds our testcase to a bug somebody already filed, where it asks the dev to cover this extra variant as well. It never goes in a new ticket's description, and never in a comment on a ticket filed in this session - there the testcase already IS the bug, so the line says nothing.
- Scope = public generic bugs (crash / assert / UB / ASAN / wrong result) in project **MDEV**.
- **The project follows the code, and that is not a question to ask.** A defect in code that only the Enterprise Server tree carries is a **MENT** bug. MDEV is for a defect present in Community Server, and its `--es-version` field then carries the ES coverage as well. Read the code on both sides before naming the project.
- The Jira body IS the `~/b` report block, near-verbatim. Do not re-prose it. Match the existing house style - it is already encoded in `b`/`bs`/`br`.
- Every testcase SQL statement stays on ONE unbroken line - in `log_jira_ticket.body`, the eb file, the `.test`, AND in any chat display. Wrapping/splitting a line breaks pquery/reducer/MTR replay. When presenting CLI + MTR testcases, stack them as separate full-width blocks; never side-by-side (it wraps lines).
- NEVER post a comment (`~/jira --comment`) on the user's behalf without BOTH (a) the user's explicit instruction to comment AND (b) the user's review and approval of the EXACT, literal comment text. Comments are outward-facing - draft it in a file, show it as its full path, with no `cat` in front, wait for sign-off; never auto-post.
- A comment on a ticket pings every watcher plus the creator, so it interrupts real people who did not ask to be interrupted. That sets the bar: post when the comment carries something they need, and never when it only restates or tidies what is there.
- **Read the whole ticket before you draft a comment, and add to it.** Pull the description, every comment, the work log (`/rest/api/2/issue/<KEY>/worklog`, where anyone may have left additional comments) and the links with the Jira login, and read them. Then write only what the ticket does not already hold. A sweep row that repeats a test the reporter already ran, or a restatement of a conclusion already in the description, is not a contribution - it reads as redoing their work, and worse as correcting it. Say what you bring and stop: a version the ticket does not cover, an additional different testcase, a case it has not seen, a measurement nobody took. Where your finding narrows something already there, say only what is new about it. If it turns out you cannot answer a question the ticket asks, say so in one line and give the bound you did establish; do not restate the part already known as if it were the answer.
- All deliverable prose is timeless and literal (CLAUDE.md). No "fixed in", "re-scored", build-internal paths, or `MD<DDMMYY>`/`EMD` shorthand in the Jira body - use CS/ES + version.
- Ticket prose follows the writing rules in `~/mariadb-qa/claude/writing/rules/common.md` and `rules/role-tester.md`; read them before you write. If a voice profile skill is installed (`voice-profile` from that writing kit, or `voice-profile-comments-prose`), load it as well and follow it for the ticket prose.

## Tools used

| Tool | Role |
|---|---|
| `~/jira` (`log_jira_ticket.sh`) | files the MDEV ticket; also `--comment <KEY>`, `--link <KEY> --relates <KEY>`, `--edit <KEY>` (additively add Affects/Fix versions to an existing issue; `-s 'New title'` sets the title; `--priority Critical` sets the priority; `--description-file F` replaces the description), `--createmeta`, `--whoami`; 3x-confirm (`-y` to skip for a directly-instructed edit) |
| `~/b` / `~/bs` / `~/br` | bug report (regular / SAN / replication); run inside a basedir; tees to `report.log` |
| `~/tcp` (`testcase_prettify.sh`) | prettify testcase; converts `--sql_mode=` header to `SET sql_mode='';` |
| `~/t` / `~/tt` | UniqueID; UniqueID + known-bugs scan + Jira search URLs |
| `~/stack` | the Jira-ready stack block for the core in the current dir; the ONLY way to produce a stack for a report or comment |
| `~/st` / `./anc` / `./all` / `./test` / `./multirun_loop` | basedir setup + repro loop |
| `~/i <trialnum>` | trial info (run from the workdir); the `BASEDIR`/`REPLICATION` lines |
| `~/dt <trialnum>` | delete a trial in a workdir |
| `~/eb` / `~/kb` / `~/kba` / `ca` | register testcase (vi, then `git add` on exit) / known UniqueID / SAN UniqueID / clean known trials - `ca` is automatic while a `my_cleanup_script` screen runs |
| `cd /test && bash gendirs.sh` | enumerate available basedirs/versions |

---

## Step 1 - Locate and gate the reduced testcase

`cd <trial-dir>`. Reduced output files are named `<N>.sql_out`, `<N>.sql_out_out`, ... - more `_out` = more reduced. Select the deepest-reduced file:

```bash
ls -1 *.sql_out* 2>/dev/null | grep -v '\.prev$' | awk '{n=gsub(/_out/,"_out"); print n, $0}' | sort -rn -k1,1 | head -n1 | cut -d' ' -f2-
```

**Gate:** a reduced testcase must exist. If only a raw `<N>.sql` (no `_out`) is present, STOP - the trial has not been reduced; tell the user to reduce it first (`~/sr <N>`). Read the chosen file; note its first line if it is `# mysqld options required for replay: <opts>`.

**Non-issue pre-check (do this first, it's the fastest exit).** Read the trial's `MYBUG` UID and grep `~/mariadb-qa/known_bugs.strings`(`.SAN`) and `~/mariadb-qa/REGEX_ERRORS_FILTER.info` for the error/UID. If it is tagged a documented **non-issue** (e.g. `## SPECIAL-NN (non-issue)`, or a `Presumed non-issue` note - like `INSERT after DISCARD TABLESPACE` = SPECIAL-33), STOP: it is expected behaviour, not a bug. Skip it (`ca`/clean already disposes of matching trials). Do not reduce/report/file.

## Step 2 - Reduce further by hand, then prettify (and verify repro)

Reduce against the version where it reproduces, so `~/b` later carries a real backtrace and step 3 can compute the UniqueID.

1. **Find the basedir.** The trial dir is `<workdir>/<trialnum>`; from the workdir run `~/i <trialnum> | grep -E 'BASEDIR|REPLICATION'` (do NOT grep `reducer<N>.sh` - its `BASEDIR=` is a `<set_below...>` placeholder; and `~/i` must run from the workdir, not inside the trial dir). The reproducing basedir is often a `UBASAN_`/`MSAN_` build - for the regular `~/b` report strip that prefix to its non-SAN sibling of the same version (`UBASAN_MD050626-...-13.1.0-...-dbg` -> `MD050626-...-13.1.0-...-dbg`); keep the SAN basedir for step 5 (`~/bs`). If the wanted basedir is gone, pick the closest version from `cd /test && bash gendirs.sh`. Prefer the **dbg** basedir of the reproducing version (asserts/SIGABRT and clean frames come from dbg), EXCEPT where step 1a shows the target UniqueID only appears in `opt` - then reduce in `opt`. Replication trials show `MASTER_EXTRA`/`SLAVE_EXTRA`/`REPL_EXTRA` lines in `~/i <trialnum>` - treat those as REPLICATION=1.

1a. **The target UniqueID is the one `pr` shows, and BOTH the `opt` and the `dbg` UniqueID must be captured** (here, and dedup'd separately in step 3).

   `pr`, run in the workdir, lists the UniqueID the run saved. That exact string is the reduction target: if reduction ends on a different UniqueID, the result is a different bug and belongs to a different ticket. Reduce against the basedir flavour the run used, so the UID stays comparable.

   Run the finished testcase in the `opt` AND the `dbg` basedir of the same version and record `~/t` from each. **The two builds routinely report DIFFERENT UniqueIDs for one testcase**, because a `DBUG_ASSERT` present only in `dbg` fires earlier on the same code path and masks a release-only `ut_a`/SIGSEGV further down, while `opt` does not contain that assertion and runs on to the later abort. One build can therefore read "NEW" while the other is an exact `## MDEV` hit, for what is one and the same bug.

   Both readings are load-bearing. If EITHER UniqueID is a live `## MDEV` hit, the finding belongs to that MDEV: the other build's UniqueID is the same defect seen in a different build mode, not a second bug, so the disposition is a comment on that MDEV rather than a new ticket. What makes such a comment worth posting is the delta - most often that the variant crashes an OPTIMIZED build where the ticket's own testcases do not. Establish that by running the ticket's registered testcases from `~/mariadb-qa/BUGS/MDEV-<key>.sql` in the `opt` basedir. For example, the ticket's testcases assert in `dbg` only, while our variant also aborts in `opt`.

   Carry both UniqueIDs, labelled by build, into the step 8 overview and into the report body.
2. **Prepare it (fallback).** Gendirs basedirs are normally already prepared. If the chosen basedir lacks `./all`/`./test` etc. (e.g. a freshly-built newest version), run `~/st` once to generate them.
3. **Carry the header options.** The `# mysqld options required for replay: <opts>` line is a marker, NOT auto-applied by `./start`. Pass `<opts>` as the `MYEXTRA` arg to `./all_no_cl`. Reducer often leaves these even when unneeded (it did not reach stage 8) - test repro both WITH and WITHOUT them and keep only what is load-bearing. `--sql_mode=` and `--bin-log`/`--log_bin` are common keepers; `--sql_mode=` belongs in the testcase as `SET sql_mode='';` (tcp converts it).
4. **Repro loop** (manual cycle): `./all_no_cl <opts>` (fresh datadir) -> `./test` (replays `in.sql`) -> check `ls ./data/core*`. Core present -> run `~/t`, compare its UniqueID to the trial's original (the assert + top frame should match; lower frames may differ by build). Same bug = still reproduces. For sporadic bugs use `./multirun_loop` with `export BUG='<UniqueID>'` (or `export ELBUG='<errlog string>'` for non-core error-log bugs). A loop >=90s is treated as a hang.

   **Drive this cycle with the basedir's own scripts only - do NOT write a wrapper.** No helper/driver/batch script around `./all_no_cl` + `./test` + `~/t`, and no substitute verdict: reading the error log for the assert text is NOT a UniqueID, so it cannot stand in for `~/t` when deciding whether a cut held. Run one cycle per step and read `~/t`. `./multirun_loop` is the framework's loop when one is needed. The same applies to every deliverable block: the stack comes from `~/stack`, the report body from `~/b`'s `report.log`, the prettified testcase from `~/tcp` - used as emitted, never rebuilt or trimmed by hand.
5. **Hand-reduce, re-checking the UniqueID after EVERY cut.** Write the candidate into `in.sql` (overwrite is fine). Cut statements/clauses/values one at a time; after each cut re-run the loop AND run `~/t` (or `~/tt`) to read the UniqueID. Keep a cut ONLY if the UniqueID still matches the target - "still crashes" is not enough; a changed UniqueID means you have reduced into a DIFFERENT bug, so revert that cut. Target the minimal testcase (typically a handful of lines); preserve required `SET` statements (e.g. `sql_mode`). Normalize identifiers to generic minimal names: a single table is `t` (its single column `c`; multiple columns `c1`,`c2`,...); multiple tables are `t1`,`t2`,...; drop index/constraint names. Normalize column TYPES the same way: plain `INT` for a number, plain `VARCHAR(n)` for a string. A reducer leaves the generated width behind, so widen it back to `INT` and re-verify; keep a `TINYINT`/`BIGINT`/`DECIMAL(p,s)` only when that width is load-bearing (an out-of-range trigger is the usual real reason), and then say so in the report. Re-verify the UniqueID after renaming. **The reducer `_out` file is a STARTING point, NOT the final testcase** - it is frequently still padded with scaffolding. **Scaffolding that only builds state is removable:** a second table, a trigger, a loop, or an `INSERT...SELECT` whose only job is to POPULATE the crashing table is not load-bearing in itself - trace the crashing table's final rows (values AND NULLs) and reproduce them with direct `INSERT`s, then drop the helper table/trigger and re-verify the UniqueID. Likewise drop any column the crash query never reads, and any row count above the minimum that still fires. Always ATTEMPT to remove or simplify an `INSERT DELAYED` (try plain `INSERT`, or drop it) - the delayed-insert worker is sometimes load-bearing (its THD participates in the crash), so keep it ONLY if removal/simplification breaks the UID. **Final-pass idiom cuts:** once the testcase is otherwise minimal, do a last pass trying to drop each reducer "wrapper" idiom and re-verify the UID after each: `SET sql_mode='';` (often a no-longer-needed artifact once values are clean), `CREATE OR REPLACE TABLE` -> plain `CREATE TABLE`, `INSERT DELAYED` -> `INSERT`, explicit `ENGINE=InnoDB` -> default engine. Keep each only if its removal breaks repro. If the testcase still contains a table, trigger, column, or option the crash path does not touch, it is NOT minimal - keep cutting. **Engine/plugin red herring:** under `SET sql_mode=''` an `ENGINE=<X>` for an unloaded engine silently substitutes the default engine (a warning, not an error), so `ENGINE=CONNECT` may actually be an InnoDB table - confirm the real engine with `SELECT ENGINE FROM information_schema.tables WHERE table_name='...'` and reduce to the engine that genuinely triggers it. The same substitution makes a build look "clean" only because the engine differs there (plugin not loaded), so confirm the same engine is in effect when comparing builds. **Is InnoDB load-bearing?** If the testcase carries `ENGINE=InnoDB`, re-test on the default engine (drop the explicit `ENGINE=`). If it still reproduces, InnoDB is NOT required - leave the table `ENGINE`-less so the MTR testcase needs no `--source include/have_innodb.inc`. Keep `ENGINE=InnoDB` (and the `have_innodb.inc` guard) ONLY when the bug is genuinely InnoDB-specific - and then add `Storage Engine - InnoDB` to the components (step 5). Same rule for any engine guard (`have_partition.inc`, `have_rocksdb.inc`, ...): require the include only when that engine is load-bearing, and reflect a load-bearing engine in the components.
6. **Prettify.** Run `~/tcp in.sql` and adopt its output (strips backticks, normalises spacing/case, converts the `--sql_mode=` header to `SET sql_mode='';`). tcp is beta: it can break repro, AND it sometimes gets things clearly wrong (such as lowercasing a function name, or inserting a space before `(` as in `char_length (c)`). Re-run the loop on the prettified testcase to confirm it still fires, and hand-fix anything tcp clearly mangled (restore correct function casing, remove stray spaces). If you spot a clear, general `~/tcp` improvement, propose it to the user as a question - do not silently patch `~/tcp`.

**Gate:** `~/tcp` has been run; the testcase is truly minimal and re-verified to reproduce; you have the UniqueID and a core in the basedir.

## Step 3 - Duplicate check (do this EARLY, before `~/b`)

With a reproducing basedir (core present), run the dedup now - a duplicate must not cost a full version sweep. Dedup needs ONLY `~/tt`'s output (the String Scan + the dedup URLs). Do NOT extract or analyse the gdb backtrace / "debug section" to do dedup - `~/tt`'s URL already encodes the significant frames and yields the same result. (The backtrace is captured later, in step 4, for the report body only.)

**Run this whole step ONCE PER BUILD FLAVOUR the testcase crashes** - `~/tt` in the `opt` basedir and `~/tt` in the `dbg` basedir (plus the SAN basedir when a SAN UniqueID fired). Per step 1a the two flavours often carry different UniqueIDs for one testcase, and a single-flavour dedup is how an existing ticket gets missed and a duplicate filed. A live `## MDEV` hit on ANY flavour decides the disposition for the whole finding.

1. **Known-bugs scan** - `~/tt` in the basedir prints `----- String Scan -----`: `BUG NOT FOUND IN KNOWN BUGS LIST!` (new), `ALREADY KNOWN BUG! ## MDEV-xxxxx` (live duplicate), or `ALREADY KNOWN *PREVIOUSLY FIXED*... ## MDEV-xxxxx` (fixed - check for re-emergence/regression). **Read the ENTIRE String Scan, not just its first line.** When it reports `BUG NOT FOUND (IDENTICALLY)` it then prints `HOWEVER A PARTIAL MATCH BASED ON THE Nth FRAME ... :` FOLLOWED BY the matching known_bugs lines, each tagged `## MDEV-xxxxx` - those listed lines ARE the candidate duplicate(s). NEVER `grep`/`head` the String Scan down to its header (that discards the `## MDEV` lines and is exactly how a real dup gets missed). A `## MDEV-xxxxx` partial-frame match on the same function/file is very likely THAT MDEV: one ticket covers ALL frame/operation variants its `## MDEV`-tagged lines carry, so do NOT promote it to "new/distinct site" on a different frame, file line, or the ticket's SUMMARY wording - that judgement belongs to step 3.3 (testcase-SQL comparison), not to a line/operator diff. Two local cross-checks confirm the same dup with no web search: `grep` `~/mariadb-qa/known_bugs.strings`(`.SAN`) for the crashing FUNCTION (not only the exact UID), and read `~/mariadb-qa/BUGS/MDEV-<key>.sql` (`eb <key>`) for its registered testcases.
2. **Authenticated JQL search - use `tt`'s EXACT emitted URLs; never hand-build the query.** `~/tt` prints up to two `----- Search URL ... -----` lines (a 3-frame URL always; an assert-message URL for asserts). `tt` owns the frame selection and the exact-phrase quoting - do NOT re-pick frames, re-quote, or add/drop terms. Show the user the URLs verbatim, and run each URL's encoded `?jql=` UNCHANGED through the REST search:

  ```bash
  cd <reproducing-basedir>          # frames are build-dependent: run tt where the reported stack came from
  AUTH="user = \"$(< ~/.config/mariadb-qa/jira.email):$(< ~/.config/mariadb-qa/jira.pat)\""
  TTOUT="$(~/tt 2>/dev/null)"
  printf '%s\n' "$TTOUT" | grep -A1 'Search URL' | grep '^https'   # the URLs, verbatim, for the user to click
  while IFS= read -r U; do
    JQL="${U#*\?jql=}"              # already-encoded jql, used UNCHANGED
    echo "== $U"
    curl -sS -K <(echo "$AUTH") -H 'Accept: application/json' \
      "https://mariadb.atlassian.net/rest/api/2/search/jql?jql=${JQL}&fields=key,summary,status,resolution&maxResults=25" \
      | jq -r '.issues[]? | "\(.key)\t\(.fields.status.name)\t\(.fields.resolution.name // "-")\t\(.fields.summary)"'
  done < <(printf '%s\n' "$TTOUT" | grep -A1 'Search URL' | grep '^https')
  ```

  Report what `tt`'s URLs actually return - do not substitute your own frame choice or "which frames matter" judgement for `tt`'s.

  Note the time you read the results, with `date --iso-8601=seconds`. Step 9 passes it to `~/jira` as `--dedup-since`, and each URL as a `--dedup-jql`, so the same searches run again right before the create.

3. **Evaluate the testcase SQL against each candidate (gate).** The candidate set is EXACTLY what `tt`'s URLs return - primarily the first (3-frame) URL. NEVER introduce tickets from elsewhere, from the broad assert-message family, or from your own recall; that sprawl is the failure mode to avoid. For each `tt` hit, open its testcase/description and compare the SQL features actually used - `TRIGGER`, partitioning, virtual columns, system versioning, engine, optimizer switches, the specific clause. Reject any candidate carrying a distinguishing feature ours lacks (or vice-versa): e.g. `ALTER ... TRANSACTIONAL=1`, `SET optimizer_switch='mrr=on'`, or a required `TRIGGER` - none of which match a testcase without them. Treat as a duplicate only when the crash signature AND the testcase shape align. If EVERY `tt` hit is rejected, the bug is NEW - file it; do NOT manufacture a duplicate.

**Decision:**

- **Clearly new** (no live match) -> proceed to step 4.
- **Likely duplicate, or fixed-but-reproduces** -> STOP, do NOT file a new ticket, and present the user a short menu. For a duplicate the DEFAULT is to register (not delete):

  | Option | Action |
  |---|---|
  | Register + eb (almost always do all three; never for a ticket at a security level, see step 11) | (1) Add the UniqueID to `kb` (crash/error) and/or `kba` (SAN) tagged `## <KEY>` (col-176, step 11) - other runs hit this bug and must be recognised/filtered. (2) `eb` OUR testcase into `BUGS/<KEY>.sql` as a distinct testcase - if a testcase is already there (e.g. a non-framework reporter's you derived, or another variant), leave ONE blank line before ours; `git add`. eb collects ALL testcases for the bug locally, regardless of whether we also comment. (3) `ca` to clean matching trials. |
  | Comment to the ticket (post for a stack variant or a substantially different testcase) | Post a note when EITHER our testcase SUBSTANTIALLY differs from the dup's (different SQL structure, even if the UID is identical) OR ours is a **stack variant** of the dup (a different UID / frames / call path into the SAME bug) - a variant stack tells the dev the bug is reachable another way, so a variant USUALLY warrants a short note even when the SQL is similar. Intro `Ran into this one also. CLI testcase:` (label `CLI testcase` unless you have verified it in MTR) + the testcase (`{code:sql}`) + `Leads to:` + `~/stack` output, verbatim - it already supplies the `{noformat:title=<version banner>}` header, so never write a title yourself or paste a bare UniqueID into one. If the STACK/UID differs from the ticket's, frame the intro as `Additional testcase with slight stack variation:` and give the intro no mechanism explanation - the stack and the testcase carry it. **A comment is leaner than a report - it carries only what the ticket does not already have:**

  - **dbg stack only.** Add the opt stack ONLY when it is new compared with what the ticket already carries. Do not post both as a matter of course.
  - **Never repeat a stack the ticket already has.** When the stack you would post is already there, drop the block and write one line instead: `Same stack as the one above`, or `Same stack as one of the ones above` when the ticket carries several. When both your dbg and opt stacks are already there, that single line replaces both blocks - post the testcase and the line.
  - **Never include the `Setup:` block.** It is report-only; in a comment it is noise.
  - **A *SAN block goes in only when the ticket has no SAN data for this path.** Then it is `~/stack`'s sanitizer block, on its own, without `Setup:`.
  - **No matrix.** Where the affected versions matter, name them in one sentence, such as `Also affects 13.1 and 13.2, and ES 10.6, 11.4, 11.8 and 12.3.` ALWAYS end the comment with the line `Please also test any fixes with this testcase.` (so the dev validates the fix against this variant too). That line belongs ONLY to a comment on a PRE-EXISTING bug - one somebody else already filed, where our testcase is an extra variant the dev has to cover too. Never put it in a new ticket's description, and never in a comment on a ticket filed in this session. "Substantially differs" is judged against ALL existing testcases in the issue - the description AND every comment (some may be the user's own); read them first, and post only when this testcase adds a genuinely new path/index/version (e.g. DESC vs ASC, skip_nulls vs next_min, a newer regression range). Present the LITERAL text for approval as its full path, with no `cat` in front. Only after the approval, post it with `~/jira --comment <KEY> --description-file <file> -y`; NEVER auto-post (hard rule). Minor diffs only -> skip the comment (the eb-append already captured it). |
  | Extend the dup's versions | When our repro confirms the bug live on a NEWER mainline GA than the issue lists (e.g. it lists up to `12.1(EOL)` but crashes on `13.1`/`13.2` builds), ADD those versions to the existing issue rather than commenting the same testcase. **All THREE version fields move together - Affects, Affects ES and Fix Version.** Extending Affects while leaving Fix Version behind is an incomplete edit. Derive Fix the same way as for a new ticket: every affected CS branch except the single newest, which gets it by up-merge. So with main at 13.3, a run confirming 13.1, 13.2 and 13.3 adds all three to Affects and adds 13.1 and 13.2 to Fix. `~/jira --edit <KEY> --affects-version 13.1 --affects-version 13.2 --affects-version 13.3 --es-version 12.3 --fix-version 13.1 --fix-version 13.2` (additive PUT, never replaces; **mainline X.Y names only - `13.1`, NOT `13.1.2`**; Fix excludes the newest branch, which gets the fix by up-merge; never add an EOL branch, step 7). `-y` to skip the 3x prompt for this directly-instructed edit. Validate each name exists via `/rest/api/2/project/MDEV/versions` first. Prefer this over a comment when the testcase/mechanism is the SAME and only the affected range differs. |
  | File as a new/distinct bug | Genuinely distinct, or the match is CLOSED and still reproduces (incomplete fix / missed variant / regression) -> proceed to step 4, and link the closed key as `Relates`. A closed ticket is never reopened, so this is the ONLY route for a post-fix reproducer. |
  | Skip / delete the trial | Rare: `~/dt <trialnum>` is almost never used here - registering + `ca` already disposes of matching trials. Skip/delete only if not even worth registering. |

  Lead with the closest existing key and your same-root-cause assessment so the choice is informed.

  **Bring the finished work with the menu, not after it.** A duplicate is not a reason to present less. Before showing the menu, complete every artifact the recommended option needs, so a single answer is enough to execute:

  - the hand-reduced testcase, re-verified;
  - the MTR testcase, verified as a reverse gate - failing on an affected build AND passing where the behaviour is correct (the reference vendor's build serves for that when no fixed build exists);
  - the Bug Detection Matrix, swept over the `gendirs.sh` set;
  - the comment text drafted IN FULL in its file, per the comment rules above and the voice profile, shown as its full path, with no `cat` in front;
  - the version extension, ready to run, shown as the version lines of the step 8 fields fence, never as its `~/jira` command;
  - the `BUGS/<KEY>.sql` content, ready to write.

  Where a drafted line depends on which option is chosen (a comment saying "I have added these to the ticket" when the version edit may not happen), say so in one line beside the draft and give the alternative wording. Do not use it as a reason to postpone the draft.

**Reporter / logging origin (check this for a duplicate).** Whether the dup's UniqueID is already in `kb`/`kba` depends on who logged it and how:

- **Framework-logged** (loggers who use `b`/`br`/`bs`; the tell is a bug-report-style body: `{code:sql}` testcase + version build-tag `{noformat}` blocks + a Bug Detection Version Matrix): their UniqueID is already registered in `kb`/`kba`, so `tt`'s String Scan will recognise it.
- **Non-framework reporters** (free-form testcase, no UID): their bug's UniqueID is NOT in `kb`/`kba`. So `tt`'s String Scan may say "NOT FOUND" even when it IS a known bug. For these: RUN the reporter's testcase (CLI - drop `--source`/cleanup - or MTR) on a matching build to derive its UID, register it (`kb`/`kba`, col-176), and `eb` a CLI version to `BUGS/<KEY>.sql` (`git add`). Then compare THEIR UID to ours: an identical UID means ours is the SAME bug (not a "stack variation" - no comment); only a genuinely different stack makes ours a variation worth a comment.

**Gate:** the new-vs-duplicate call is grounded in `tt`'s actual URL hits AND a testcase-SQL comparison (step 3.3) - never frames/assert alone. For a dup logged by a non-framework reporter, also derive+register its UID (above).  Also capture any same-family-but-not-duplicate `tt` hit (e.g. an adjacent assert / code-path sibling) as a **related** issue, to propose for linking in step 10.

## Step 3b - Where the defect lives (bundled third-party libraries)

The server bundles a few genuinely third-party libraries - WolfSSL, PCRE2 and zlib - and a bug can sit in one of them rather than in the server's own code. Settle that before generating a report, because it decides where the fix can land. Most other bundled code is ours, so a bug there is an ordinary MDEV.

- **Solely in the library.** The server calls the library the documented way and the library answers wrongly. Nothing in the server tree is wrong, so nothing in it can be fixed, and an MDEV can only wait on the library. Open an issue in that project's own tracker (all three take GitHub issues) and say so in the report. Filing upstream is not a developer-only task - a tester files there directly.
- **The server, at the boundary.** The library is correct and the server uses it wrongly, or the server can hold the line itself whatever the library does: an option that never reaches the library, an unchecked length before the call, a check the server owns. This is an MDEV and the fix is in our tree.
- **Both.** The library should change and the server can also guard. File the MDEV for the server-side guard and open the upstream issue for the library, each referencing the other so neither waits on the other to move.

How to tell them apart: build the same source two ways where you can, one against the bundled library and one against the system one, and run the testcase on both. A failure on one build only points at the library. A failure on both points at our code.

Where the route is upstream or both, name the library, the version and the function in the report, and put the upstream issue URL in the ticket once it exists.

## Step 4 - Generate the bug report

Copy the minimal testcase into the matching mainline basedir as `in.sql` and run the report there. Basedir naming (`gendirs.sh`): `MD`=CS, `EMD`=ES, `MS`=MySQL; the 6 digits are the build date; `mariadb-X.Y.Z` gives the version; `-dbg`/`-opt` is the build type.

- Run `~/b` from the reproducing **dbg** basedir (so the in-block stack is a real `gdb bt`; an opt-only basedir prints "DID NOT CRASH"). `~/b` sweeps every gendirs version and builds the Bug Detection Matrix.
- **The CWD basedir MUST be a `gendirs.sh` entry** or `~/b` asserts ("the current directory ... is not included in gendirs.sh"). A trial's recorded `BASEDIR` is often a NON-gendirs build (e.g. `MD100426-13.0.1` when gendirs' 13.0 is the newer `MD210526-13.0.1`). In that case copy the testcase to the gendirs **dbg** basedir of the reproducing version (`cd /test && bash gendirs.sh | grep -E '^(MD|EMD).*<ver>.*-dbg$'`), verify it still crashes there, then run `~/b`.
- Run `~/br` **as well** only if the bug is replication-related (replication trial, or needs `--bin-log`).
- The SAN check is step 5; run it as `~/b SAN` (the `~/bs`/`~/br`/`~/bm` shell aliases are not callable from a non-interactive shell - invoke `~/b SAN` / `~/b REPL` / `~/b MSAN`).
- **Options**: `~/b` does NOT take mysqld options as CLI args (it errors `set: --: invalid option` and aborts). Pass them via the in.sql FIRST-LINE header `# mysqld options required for replay: --opt1 --opt2`; `~/b` parses that header and applies it to every sweep server (and so does the SAN/REPL variant). `--log_bin` is the common one (RESET MASTER / binlog-path bugs); keep the header line in `testcase.sql` too.

`~/b` tees to `report.log`. The Jira body is the block between these literal markers:

```
-------------------- BUG REPORT --------------------
   ```sql ... testcase ... ```
   Leads to:
   **<CS/ES version build tag>** ``` ... gdb bt / assert line ... ```
   **Bug Detection Matrix** ``` ... per-version rows ... ```
-------------------- /BUG REPORT --------------------
```

```bash
sed -n '/^-------------------- BUG REPORT --------------------$/,/^-------------------- \/BUG REPORT --------------------$/p' report.log | sed '1d;$d'
```

Leave the `**Bug Detection Matrix**` title and its block out of the body. It stays in `report.log`, and step 7 reads the version fields from it.

**Prose paragraphs must be a single unwrapped line.** `~/b` hard-wraps the explanatory prose; un-wrap each prose paragraph to one line (only code blocks keep their line structure). **Never clobber the user's edits on a filed ticket:** `~/jira --edit KEY --description-file <file>` replaces the whole description, so before it, re-fetch the live description and carry forward any manual edits the user made, then sync the local `log_jira_ticket.body`/`.txt`.

**Never replace a tool-emitted block with your own prose, and never drop one other than a matrix.** The body keeps the `~/b` shape, in this order: the `Likely cause:` line, testcase, `Leads to:`, crash stack, then (when a SAN issue fired) SAN stack and `Setup:`. Neither matrix goes in, and no sentence such as "also reproducing on ES 10.6, 11.4, 11.8" takes its place: the version fields carry that. If a matrix row looks wrong - a `No bug found` cell that a direct re-run contradicts - RE-RUN `~/b` and regenerate the matrix before you set the fields; never hand-edit a row.

**The body opens with one `Likely cause:` line, above the testcase.** It names the commit or range that most likely brought the bug in, with its MDEV, or it says the bug is older and which older version has it too. A guess is fine, but base it on something: the oldest affected row of the matrix, `git blame` or `git log -L` on the frame functions in the full clone under `/test/git-bisect/<ver>`, and where it helps a run on a build from before the suspected change. Cite a commit by the full SHA from `git rev-parse`. The one build that shows the cause is not a version list; the versions stay in the matrix. The `is caused by` link (step 10) names the same ticket: the change whose code fails, also when a build from before it fails the same way. A regression goes in the `regression` and `regression-X.Y` labels (step 7), never in a sentence such as "This is a regression."; the line gives only the evidence, such as an older version without the bug. When the failing code is older than the ticket that seems to cause it, the link to that ticket is `Relates`, and the older change gets the `is caused by` link.

Write the line in full sentences. Say what the named change did, in words, and what an older version does instead. A bare ticket key, or a short form such as "the MDEV-NNNNN assertion" or "from before it", tells most readers nothing. The forms:

```
Likely cause: MDEV-NNNNN, commit <full SHA>, which added <the feature> in CS X.Y.Z. It <does what>, but not <what it misses>.
Likely cause: MDEV-NNNNN, commit <full SHA>, which changed {{<function>()}} in CS X.Y.Z. CS X.Y.W, which does not have that change, gives the right result.
Likely cause: old code in {{<function>()}}, not a recent change. CS X.Y.Z has the bug too.
Likely cause: a change between CS X.Y.A and X.Y.B, in the range <full SHA>..<full SHA>, which <changed what>.
```

**MySQL values go in a small table.** For a wrong result, run the testcase on the MySQL builds too, older versions included, with a test that prints the value: a matrix `Yes` only says that the gate failed. When MySQL gives other values than we do, paste them after the prose, in a block of their own:

```
{noformat:title=MySQL}
+--------+--------+--------+
| MySQL  | Finds  | Engine |
+--------+--------+--------+
| 5.5.62 | no row | MyISAM |
| 5.6.51 | 20     | MyISAM |
| 8.0.36 | 2      | InnoDB |
+--------+--------+--------+
{noformat}
```

When MySQL does not have the feature, or gives no result to compare, leave MySQL out. The same values set the `upstream-X.Y` labels (step 7). For a crash, the MySQL rows of the matrix set them.

**Gate:** a well-formed report with a real stack (not "DID NOT CRASH") and a Bug Detection Matrix that shows the bug present in at least one row.

**Pre-file gate - reconcile the matrix against commit / up-merge status (CRITICAL).** The matrix is a snapshot of specific build COMMITS. A build's version STRING or date does NOT prove the fix is present: a build labelled `12.3.2` but cut before the `12.3.2` fix commit still crashes, and a clean cell can mean "already fixed in that build", not "unaffected". MariaDB lands a fix in the earliest affected GA branch and up-merges OLDEST->NEWEST in stages, giving two traps:

- **Newest clean, older crash - investigate, never assume "fixed".** A newer-branch-only difference does NOT by itself prove a fix: the newest branch may simply behave DIFFERENTLY (divergent code) while the older branches stay genuinely affected. Treat it only as a TRIGGER to check fix status; the verdict comes from the fixing commit, not the cross-build behaviour. (1) Identify the `Closed/Fixed` MDEV for this crash - match on the crash FUNCTION + signal, since UniqueID frames vary by optimizer plan (`multi_update::do_updates` vs `Sql_cmd_update::update_single_table` are one `evaluate_update_default_function` root cause); `~/tt`'s SAN UID may already carry `## MDEV-xxxxx` even when the dbg crash UID reads "NEW". (2) Read which BRANCH it was fixed in (its fixVersion). Up-merge is OLD->NEW (10.6 -> 11.4 -> ... -> 13.0 -> 13.1): a fix in branch X is in X and ALL NEWER branches' current source, so a bug fixed in 12.3 is fixed in 12.3/13.0/13.1, and any older-dated build of those branches that still crashes is STALE (pre-fix). A stale pre-fix build crashing proves nothing. (3) For a variant (different frames), confirm the fix actually COVERS this path - read the fix commit (is the guard at the shared crash point, or only the other caller?) or re-test on a build of the affected branch that POST-DATES the fix commit. If the bug is fixed in its branch and that fix up-merges to every branch the matrix flagged, it is a DUPLICATE - do NOT file; register the variant UID under that MDEV (step 11) so stale-build occurrences are recognised, and report it.
- **Fix on the way (old branches clean, newest crashes).** A fix may already be in an older branch (e.g. 10.6) but not yet up-merged to the newest (e.g. 13.1) - up-merge is staged. Such a bug is not a finding: it is a duplicate of the fixed ticket, and it clears on the next merge. Register its UniqueID under that ticket (step 11), and do not file it. Check the branch heads in a full clone with `git merge-base --is-ancestor <fix commit> origin/<branch>`. Only a variant that the fix does not cover is a new bug; test it on the older branch, which has the fix.

Only when a build that POST-DATES any candidate fix STILL reproduces is it a live, fileable bug. Set Affects = branches affected AND not-yet-fixed in current source, Fix = branches where the fix has/will land; never infer fix presence from a version string or build date alone.

### Step 4a - Feature-only variant (no mainline match)

If the bug reproduces only on a feature-branch build excluded from `gendirs.sh` (e.g. `MDEV-NNNNN_*`), there is no mainline matrix. The feature ships ~4 builds - `MDEV-..._MD...-opt`, `...-dbg`, `MDEV-...UBASAN...-opt`, `...-dbg` (or similar). Test the testcase against each; include only the stacks that fire:

- Run `~/stack` in each build that fires and use its output verbatim. It emits the assert block plus ONE stack, each with the version banner as its title - the *SAN / Valgrind block on a sanitizer build, otherwise the gdb backtrace. Never read `log/master.err` yourself to build either.
- No SAN issue -> omit SAN. No crash on a build -> omit it.

Result: **no Bug Detection Matrix, just 2-4 stacks**. Affects/Fix come from the feature build's version; the description references the feature MDEV.

### Step 4b - When `~/b` cannot run

First check that it really cannot. Plain `b` looks for crashes and asserts in the error logs as well as for core files. `bs`/`bm`/`bt`/`bv` take a search string as their argument, so a sanitizer or Valgrind text works. `bug_report.sh` itself honours `export TEXT='<string>'` for any other error-log text.

Only when none of those fits - a wrong result that leaves nothing in the error log, for instance - build a `b`-like report the same way the framework builds one: read `~/mariadb-qa/bug_report.sh` and the matrix chain it uses (`test_all` runs `/test/findbug_new`, which drives `gendirs.sh` plus each basedir's `./line`), and follow that output. Do not define a report or matrix layout here.

## Step 5 - SAN check and merge into the body

(Before the approval gate, so the comment the user approves in step 8 is final.) After `~/b`, read the `----- *SAN Execution of the testcase -----` mini-report (after `/BUG REPORT`). If a real `ASAN|...`/`UBSAN|...`/`MSAN|...` UniqueID appears (not "No SAN issue detected"):

1. Run `~/bs` with the same `in.sql` in the matching `UBASAN_...`/`MSAN_...` **dbg** basedir.
2. From that `bs` BUG REPORT block, take, in order: the **SAN stack** (the title line `**... UBASAN ...**` and its block, up to `==...==ABORTING` and the closing fence) and the **`Setup:`** block (`Setup:` and the block under it). Its `**SAN Bug Detection Matrix**` title and block stay out of the body, like the regular matrix.
   If `bs`'s emitted SAN stack looks incomplete, do NOT rebuild it by hand. Run `~/stack` in that SAN basedir: it emits the sanitizer block on its own, from the first sanitizer issue line through its closing `SUMMARY:` / `==ABORTING` line, in a block with the version banner as its title. Use that output verbatim. `~/stack` covers UBSAN, ASAN, MSAN, TSAN and Valgrind, picks the right start and end markers per sanitizer, and needs no core, so it also serves a UBSAN runtime error that did not abort.
   **Take the SAN stack and NOT the SAN build's core backtrace.** The body carries one stack per build flavour: the non-SAN build contributes its crash stack, the SAN build contributes its sanitizer block. A SAN build's gdb backtrace never goes in - it usually shows only the abort path. `~/stack` already enforces this, so a `~/stack` run in a SAN basedir cannot give you the wrong one.
3. Splice both **after the crash stack**, in the order SAN stack, `Setup:`. Keep the blocks verbatim. Full body order when a SAN issue fired: `Likely cause:` line > testcase > assert/crash stack > SAN stack > `Setup:`.

If SAN-only (no core), the SAN stack is the primary stack. If no SAN issue fired, skip and do not mention SAN.

## Step 6 - MTR testcase

Follow the **`mtr_testcase`** skill for the full craft (engine guards InnoDB/partition/RocksDB/Spider, Mroonga-via-INSTALL, replication setup, default-engine difference, `--error` coverage, server options, reverse-gating, run-in-place + `./mtra` for SAN, failure-signature fixes). The essentials below are the report-specific bits.

Every report needs an MTR testcase alongside the CLI one. If the exact CLI SQL runs in MTR and reproduces the same failure, it is "CLI/MTR compatible" - note that, keep one block. Otherwise craft a separate MTR version and include both. Idioms:

- Default engine: standalone CLI defaults to InnoDB; the MTR main suite does not. If the bug needs InnoDB, add `--source include/have_innodb.inc` (and/or explicit `ENGINE=InnoDB`).
- Expected errors: gate any statement that legitimately errors with `--error <ER_NAME|errno>` so mtr does not abort early.
- Server options: a `# mysqld options required for replay: <opt>` header becomes inline `SET` or `SET GLOBAL` where possible (`--sql_mode=` -> `SET sql_mode='';`), which is preferred, else `--mysqld=--<opt>` on the mtr run line, named on the first line of the test: `# Run with: ./mtr --mysqld=--<opt> <test>`. A developer copies the testcase block alone, so the option must show at its top. Never a `.opt`, `-master.opt` or `.cnf` file, unless `--mysqld=` cannot do it; the first line then names that file and what it holds.
- One SQL statement per line. Plain `test` db is fine for a functional crash repro.
- The simplest form that shows the bug: plain SQL first, then `DEBUG_SYNC`, then other code written for the test, such as perl or a C++ program, as the `mtr_testcase` skill (Form) sets out. A testcase outside MTR only when MTR cannot reproduce the bug, or when MTR would be very cumbersome.

Reproduce the SAME failure as the CLI testcase (fail / inverse gate): a crash kills the server; an error-message bug is gated with `--error`. Do NOT `--record` buggy output. Run it on the reproducing dbg basedir: `cd <basedir>/mariadb-test && KEEP=1 ~/mariadb-qa/claude/claude_mtr_run.sh <path>/<name>.test`.

#### The four gates

Gate 1 is part of every filing. A proposed fix is optional. When one is made, build it, prove
it with these four gates, and draft `comment_fix.txt` (step 8a) before the overview goes out.
When no fix holds after three tries, say so in the bottom line of the overview.

With no fix, gate 1 runs the test from its own file, so nothing stays in the build. `T=` holds
its full path, on more `T=$T/<rest>` lines, split at a `/`, when it does not fit in 80
characters. A test with a `# Run with:` first line puts its `--mysqld=` option on an
`O="--mysqld=--<option>"` line under the `T=` lines, and the run line ends in `$T $O`:

```bash
# Original (gate 1, must fail):
S=<affected basedir>
T=<full path of the .test>
cd $S/mariadb-test && ~/mariadb-qa/claude/claude_mtr_run.sh $T
# main.<name>_<6 characters>               [ fail ]
# <the --die text, or the assert or signal of a crash>
```

With a fix, put every testcase in one MTR test, copy the `.test` into `main/` of both basedirs
under a name of this bug, and run all four gates in this order, with `claude_mtr_run.sh` and
that name. Pick a name that no test of the build has, never a shared one such as `test_claude`,
and short enough that each gate line fits in 80 characters. The copies stay until the filing,
for gate 3, then remove them. The test that goes in the report is the one that went through the
gates, byte for byte.

1. Original must fail. The test on the affected build has to fail there, on the symptom the
   report describes: the stack, the error, the wrong result, the hang. A pass here means the
   test does not detect the bug.
2. Fixed must pass. The same test on the patched build, with the MTR summary read to the
   end. `Completed: All 1 tests were successful` can sit right below a failed post-test
   check, so the last line alone is not the verdict.
3. Same test on both sides. Diff the `.test` between the two basedirs; it must be empty.
   Without this a silent copy failure reads as a pass, and a block showing a test other than
   the one that ran proves nothing. Gate 3 is inactive at the moment.
4. Same base on both sides. Gate 2 runs on the build you patched, so both builds must come
   from the same source, differing only by `fix.diff`. The
   version string alone does not settle it: two basedirs can both say `11.8.9-6` and be
   weeks apart, so a bug fixed upstream in between reads as your patch working. The version
   and the exact revision must be identical on both sides, so read this before you read any
   other gate result:

```bash
cd <affected basedir>
source ~/mariadb-qa/version_chk_helper.source
echo "$SERVER_VERSION $SOURCE_CODE_REV"
cd <unaffected basedir>
source ~/mariadb-qa/version_chk_helper.source
echo "$SERVER_VERSION $SOURCE_CODE_REV"
```

   Two different lines means gates 1 and 2 compare apples with oranges and prove nothing.
   Build the baseline from the SAME source copy the patch came from, unpatched, and re-run
   gate 1 there. An older basedir lying around in `/tmp` or `/test` is not a baseline; it is
   a different tree.

   Never pair an Enterprise Server build with a Community Server build across gates 1 and
   2. They are two different products, so the pass side proves nothing about the fail side.
   Where the bug sits in Enterprise Server code, both sides are Enterprise Server builds;
   where it sits in Community Server code, both sides are Community Server builds. The same
   holds for any other cross-product pair, MySQL among them.

   A build that never carried the affected code is not a gate 2 side either. Its pass is
   settled before the run, so it shows nothing.

All four have to hold before there is a result. One that does not sends the work back to the
testcase, never on to the report. A later gate is unreachable once an earlier one dies, so
prove each `--die` fires: flip its expected value once on the passing build, confirm the die
text appears and reads well, then restore it.

The commands go in ONE paste-ready fenced `bash` block, split by these four headers, which
render green:

    # Original (gate 1, must fail):
    # Fixed (gate 2, must pass):
    # Diff (gate 3, must be empty):
    # Base (gate 4, must be identical):

Full absolute paths, no placeholders. All four parts go in the one block; a diff quoted only
in the prose above it is not the block.

**Never split a command line without a trailing `\`.** Each command is one line, or every
line that continues ends with a backslash. Wrap without it and the second half runs as its
own command, so the paste fails.

The terminal wraps any line past its width on its own, and that wrap carries no backslash,
so a line the reader copies off the screen is already broken. Keep every line in the block
at 80 characters or under, and split anything longer yourself with a trailing `\`, indenting
the continuation two spaces. Split between two words only, never inside a path.
Count the characters on every line of the block before you post it.

**Gate 3 is one plain `diff` of the two test files, as in the template below.** `T` holds
the tail the two test paths share, so each `diff` line is just a basedir plus `/$T` and fits
the window. No `cd` per side, no `md5sum` and no `cmp` in gate 3.

**Never put a parenthesised subshell in the block.** A multi-line `( cd ... \` construct
does not survive a paste: the terminal mangles it and bash answers
`syntax error near unexpected token '('`. Gate 4 therefore uses six plain lines, `cd`,
`source`, `echo` per side, each one a complete command with no backslash and no brackets.
The helper reassigns both variables every time it is sourced, so the second side cannot show
a stale value from the first.

**Each gate stands on its own.** Any variable a gate uses is assigned under that gate's own
header, so one header plus the lines below it can be copied and run by itself. A gate
assigns only its own variables: gate 1 sets `S`, gate 2 sets `F` and `L`, gate 3 sets `T`,
and gate 4 uses none, it writes both paths out in full. Never open the block with a shared `S=`/`F=`
preamble above the headers: that makes the reader copy two pieces to run one gate.
`L` holds the regression test list. A long list goes on more `L="$L ..."` lines, never on `\`
lines: a space the copy adds after a `\` breaks the command.

```bash
# Original (gate 1, must fail):
S=<affected basedir>
cd $S/mariadb-test && ~/mariadb-qa/claude/claude_mtr_run.sh main.<name>
# main.<name>                              [ fail ]
# <the --die text, or the assert or signal of a crash>

# Fixed (gate 2, must pass):
F=<patched basedir>
cd $F/mariadb-test && ~/mariadb-qa/claude/claude_mtr_run.sh main.<name>
# main.<name>                              [ pass ]
L="main.<test> main.<test> <suite>.<test>"
~/mariadb-qa/claude/claude_mtr_run.sh --parallel=8 --force $L
# Completed: All 3 tests were successful.
~/mariadb-qa/claude/claude_mtr_run.sh --parallel=8 --force --ps-protocol $L
# Completed: All 3 tests were successful.

# Diff (gate 3, must be empty):
T=mariadb-test/main/<name>.test
diff <affected basedir>/$T \
     <patched basedir>/$T
# (no output)

# Base (gate 4, must be identical):
cd <affected basedir>
source ~/mariadb-qa/version_chk_helper.source
echo "$SERVER_VERSION $SOURCE_CODE_REV"
# <version> <full revision>
cd <patched basedir>
source ~/mariadb-qa/version_chk_helper.source
echo "$SERVER_VERSION $SOURCE_CODE_REV"
# <version> <full revision>
```

In the reply, the result of each command goes on `#` lines right under it, so the results
show green: the `[ fail ]` line with the failure text, the `[ pass ]` line, the `Completed:`
line of each regression run, `(no output)` for gate 3, and the version line of each side for
gate 4. Gate 2 also runs a handful of existing tests of the area, once as they are and once
with `--ps-protocol`, with the test names in `L`.

The test directory is `mariadb-test` on 11.4 and newer and `mysql-test` on 10.11, so use the
one the basedir has.

Where you need the history between two revisions - to see whether the asserting file changed
at all - remember the `/test/<ver>` trees are shallow, so `git log <old>..<new>` there fails
with an invalid revision range. `/test/git-bisect/<ver>` holds a full clone for the CS
branches. For a branch with no full clone, an ES branch among them, take a deep clone of that
branch and read the history there.

A new bug has no fixed build, so BUILD one: apply the narrow fix in a `/tmp` source copy
through the `build-fix-diff` skill, and run gate 2 against that basedir. An older or an
unaffected build that passes is not gate 2. Do not ask whether to build it; building it is
part of the job. Never edit the test to make something pass, and never present a removed
precondition as gate 2 - that a precondition is load-bearing is separate evidence.

A sporadic bug needs the repeat form above at BOTH gate 1 and gate 2, not one run each. A
single failing run does not establish gate 1 and a single clean run does not establish gate
2. Report the hit rate you saw on each side, and size the run so a clean result means
something at that rate.

For a suite test the path is `mariadb-test/suite/<suite>/t/<test>.test`. A galera test needs
`WSREP_PROVIDER` set, and in a command block handed to the user it goes on its own line, with
`export`, never as an inline prefix on the run line:

```bash
cd <basedir>/mariadb-test
export WSREP_PROVIDER=<provider .so>
SUITE=galera ~/mariadb-qa/claude/claude_mtr_run.sh <path>/<test>.test
```

A long inline-prefix line wraps in the terminal, and the pasted second line then reads as a
plain shell assignment, which the run does not inherit. `SUITE=` is the exception: it stays a
prefix, as an exported `SUITE` would send each later run to that suite. The run reports
`[ skipped ]  No wsrep provider library`, and a skip reads as a clean pass. Check the run said
`[ fail ]` or `[ pass ]` and not `[ skipped ]`.

Once given, the four-gate block goes in every later reply about the same run, unchanged and
complete, so the reader can re-run all four gates from the reply in front of them. A reply
about anything else leaves it out, such as a side bug found on the way or a ticket filed for
it. Those gates do not test that work, so there the block reads as the gates for the wrong
bug. Once the ticket or comment is posted, later replies leave the block out as well.

Never a `.result` file: do not record one, do not gate on one, do not deliver one.

**An MTR run goes through `claude_mtr_run.sh`, in the `/test` build.** It gives MTR a var directory, ports and a test copy of its own, so its runs go side by side with those of other sessions and leave `mariadb-test/var/` of the basedir alone. Run it with no argument for the full text. `KEEP=1` keeps the var directory: the last two output lines give the directory for `~/t`, `~/tt` and `~/stack`, and the `rm -rf` line to run when done. `SUITE=<suite>` in front of the call puts the copy in that suite, and every other argument goes to MTR as it is. `--record` does not work on a test given as a file.

**A server run goes in your own copy of the basedir, never in one another session may be using.** A server run (`./anc`, `./test`) wipes `data/`, so two sessions in one basedir clobber each other's datadirs and logs. Take a fresh copy before the first server run:

```bash
B=/tmp/<short-name>
rsync -a --exclude=data --exclude=tmp --exclude=log /test/<basedir>/ "$B"/
cd "$B" && ~/st          # re-bake the path-baked helpers; without this every path still points at /test
```

Then work in `$B`. The same holds for a pre-existing `/tmp` basedir left by earlier work - it belongs to that session, so copy it rather than run a server in it. The `~/b` matrix sweep and `claude_mtr_matrix.sh` are the exception: they read the `/test` basedirs by design and start their own servers there. `claude_mtr_matrix.sh` shares its ports and its kind of var directory with `claude_mtr_run.sh`, so its sweeps run side by side and leave `mariadb-test/var/` of every basedir alone.

**A sporadic issue needs many runs, not one.** A sporadic issue, like a race, reproduces on some runs and not others, so a single green run proves nothing. Run the test many times:

```bash
~/mariadb-qa/claude/claude_mtr_run.sh --force --repeat=200 <path>/<test>.test
```

`--repeat=200` runs the test that many times. Check the count in the summary line: on a
current mtr, repeating ONE name gives one test on one worker, so `--parallel` does not spread
it and the `<name>{,,,}` brace form collapses back to a single test instead of multiplying
it. Copy the test to distinct names when you do want several workers. Watch what the failure is. For a wrong result or an error-message bug, add `--force` or mtr stops at the first failure and the set reports 1 of 1. For a CRASH this form cannot count hits at all: mtr aborts the whole run with `Server [mysqld.1 ...] failed during test run`, and `--force`, `--retry=0` and `--max-test-fail=0` make no difference - so run one invocation per attempt there, and keep `--repeat` for the side that is expected to pass. Use the same form for a Galera test (with `WSREP_PROVIDER` set). Where you do run galera tests in parallel, keep the count low - each worker starts a whole cluster, and a high count gives port conflicts. Report the hit rate you saw, for example "3 of 2000 runs", and treat a testcase as not reproducing only after a run of this size comes back clean.

**`~/tt` works in the directory that a `KEEP=1` run prints**: after the run, `cd <that directory> && ~/tt` and confirm the UniqueID equals the original - a different UniqueID means the MTR test hits a DIFFERENT bug (fix the test, do not ship it).

Fold into the body's testcase section, replacing the single SQL block:

- Compatible: keep one SQL block + the plain line `Testcase is CLI/MTR compatible`.
- Not compatible: two blocks under plain-text labels (NOT Jira headers):

  ```
  CLI Testcase:
  {code:sql}
  <cli testcase>
  {code}

  MTR Testcase:
  {code:sql}
  <mtr testcase>
  {code}
  ```

**A sporadic testcase says so in the body, and carries the label.** Where the testcase does
not reproduce on every run, close the prose with this line, Jira bold, and add the `sporadic`
label (step 7):

```
*The testcase remains lightly sporadic.*
```

Say what makes it more reliable in the same paragraph, in plain words - for example that
`max_statement_time` interrupts the query at the right point, which makes the issue less
sporadic and avoids the need for `debug_sync`. Do not write round it with a phrase like "it
still does not fire on every run".

**Gate:** the MTR testcase reproduces AND `~/tt` (run in `mariadb-test/`) returns the SAME UniqueID as the original; a sporadic testcase carries the line and the label; folded into the body. Where the four gates were asked for, they are run and their block written.

## Step 7 - Derive the Jira fields

- **Title** (synthesize - the report has none). House style: `<assert text | SIGNAL> in <function> on <SQL op>`; SAN leads with the tool (`ASAN <class> in <fn> on <op>`, `UBSAN: <message> in <fn> on <op>`). Source the signal/assert + frames from the UniqueID, the function from frame 1-2, the op from the triggering statement. **Keep it SHORT** - favour a terse op + the single load-bearing modifier over a verbose descriptive clause, and abbreviate (`w/`, `vcol`). E.g. prefer `... in Item_func_connection_id::val_int on INSERT w/ TRIGGER` over `... on INSERT into a table with a CONNECTION_ID() virtual column`. Sentence case, no terminal period.
  **A wrong result leads with the broken promise.** When a feature that must not change a query result does change it - partitioning, an index, a plan choice, a rewrite - the title says so first: `<feature> changes the query result: <what is lost>`, as on MDEV-41475: `Partitioning by TO_SECONDS(), TO_DAYS() or UNIX_TIMESTAMP() changes the query result: a row with fractional seconds is not found`. The first line of prose after the output says the same, such as `Partitioning changes the query result. Without partitioning, the query finds the row.` The mechanism comes after.
- **Versions - THREE fields, all from the Bug Detection Matrix** (rows whose UniqueID column is not "No bug found"; ignore MS rows; `Rel` is already `X.Y`). MDEV tracks CS and ES affects SEPARATELY:

  ```bash
  AUTH="user = \"$(< ~/.config/mariadb-qa/jira.email):$(< ~/.config/mariadb-qa/jira.pat)\""
  curl -sS -K <(echo "$AUTH") -H 'Accept: application/json' \
    'https://mariadb.atlassian.net/rest/api/2/project/MDEV/versions' | jq -r '.[].name'
  ```

  - **Affects Version/s** (`--affects-version`) = the **CS** rows. Map each `X.Y` to the live Jira version `X.Y` (validate against the list above). Never add an EOL branch to any version field: one named `X.Y(EOL)` in the list, or one the user has named EOL before Jira marks it. Leave it out, and say so in a bullet of the overview. An EOL entry already on a ticket stays in Affects and comes out of Fix.
  - **Affects ES Version/s** (`--es-version` -> `customfield_10270`, a labels field) = the **ES** rows, as bare `X.Y` tokens (no version validation - it is free-text labels). This is a DISTINCT field from CS Affects; populate it whenever the matrix has ES rows, otherwise it defaults to "Unknown". (There is no separate ES Fix field.)
  - **Fix Version/s** (`--fix-version`) = the CS-affected set minus the version main builds (read `VERSION` on main) - it lands by up-merge. Real Jira names only.
  - Surface all three in the overview for adjustment.
  - A clean (`No bug found`) cell can mean *already fixed in that build*, not *unaffected* (step 4 up-merge gate); a crashing older-dated cell can be *stale* (predates an up-merged fix). Reconcile each Affects/Fix entry against the fix-commit status; never set them from build version strings/dates alone.
- **Components** (1-3) - infer from the crashing subsystem/frames + SQL: `Optimizer`, `Optimizer - Window functions`, `Storage Engine - InnoDB`, `Replication`, `Parser`, `Server`, `GIS`, `Character Sets`, `Partitioning`, `Data Definition - Temporary`, `Data Manipulation - Insert`, `Stored routines`, `Triggers`, `Views`, `Virtual Columns`, `Storage Engine - <Engine>`. Component names are case- and spelling-EXACT - `~/jira` create 400s on a bad one (`Component name '<X>' is not valid`). Common traps: `Stored routines` (lowercase r), DML is split into separate `Data Manipulation - Insert` / `- Update` / `- Delete` / `- Subquery` (no combined name). Validate every `-c` against the live list before filing: `curl -sS -K <(echo "$AUTH") 'https://mariadb.atlassian.net/rest/api/2/project/MDEV/components' | jq -r '.[].name'`, with `$AUTH` as in the pre-flight. Add an engine component (`Storage Engine - InnoDB`, `Partitioning`, `Storage Engine - <X>`) ONLY when that engine is load-bearing for the repro (per the step-2 engine test) - not merely because the reduced testcase happens to use it. If InnoDB is NOT load-bearing, drop `ENGINE=InnoDB` from the testcase instead (no `have_innodb.inc` needed). **`wsrep` and `Galera` are two different components, and the project says so: `Galera` is "the galera library (libgalera_smm.so)" and `wsrep` is "wsrep-patch in the server".** A bug in server code under `#ifdef WITH_WSREP` is `wsrep`. `Galera` is for the library itself. Take both only when both are genuinely implicated. Reading a neighbouring ticket's components is not a guide here - the two are mixed up in practice.
- **Labels** - pick from in-use labels, validate each via `https://mariadb.atlassian.net/rest/api/2/jql/autocompletedata/suggestions?fieldName=labels&fieldValue=<label>`; never invent one. **NEVER post `crash` or `assertion`** as labels - they exist in Jira but are not used as tags (the crash/assert nature is already clear from the title and the body stack/assert message). **NEVER post `contribution` on a bug**, not even when the feature ticket or its sibling bugs carry it. Use specific class/context labels instead: `regression` + `regression-X.Y` (e.g. `regression-10.6`), `ASAN`/`UBSAN`/`MSAN` (the tool), the SAN class, `debug` (debug-only - opt shows "No bug found"), `optimizer_trace`, `affects-tests` (when it genuinely affects testing), `sporadic` (the testcase does not reproduce on every run). A plain crash with no regression/SAN/feature angle may carry NO labels.
  **A regression takes both `regression` and `regression-X.Y`.** It is one when the same testcase runs on the older branches and gives the right result there. X.Y is the oldest affected release series in the matrix, often the version of the change that the "is caused by" link names. Check this on every matrix, a wrong result included. For example, when 11.8 and newer give a wrong result and 11.4 gives the right one, the labels are `regression regression-11.8`. An older branch that cannot run the testcase, such as one where the CREATE fails for a missing type or collation, does not make the bug a regression.

  For an ASAN/UBSAN/MSAN bug, derive the SAN class label from the `SUMMARY:` line of the SAN log - `SUMMARY: <AddressSanitizer|UndefinedBehaviorSanitizer|MemorySanitizer>: <class> <file>:<line>` - take the `<class>` token (e.g. `null-pointer-use`, `heap-use-after-free`, `heap-buffer-overflow`, `stack-buffer-overflow`, `dynamic-stack-buffer-overflow`, `use-after-poison`, `use-of-uninitialized-value`). The SAME bug often emits DIFFERENT wording across builds at the SAME `file:line` (e.g. dbg `load of null pointer` vs opt `member access within null pointer`; both are null-pointer-use). EVERY such applicable variant the matrix sweep produced for this bug IS part of the bug - capture ALL of them for the kb/kba registration (step 11), and use the primary class as the label. (Only a SUMMARY at a genuinely DIFFERENT `file:line` belongs to a different bug.) Validate the label token before use.

  **MySQL labels.** When MySQL has the bug too, add one `upstream-X.Y` label for each MySQL version that has it (`upstream-5.5`, `upstream-5.6`, `upstream-5.7`, `upstream-8.0`, `upstream-9.1`), plus `upstream-not-8.0` when MySQL 8.0 and newer do not have it, as on MDEV-41455: `upstream-5.5 upstream-5.6 upstream-5.7 upstream-not-8.0`. Base them on the values each MySQL build gives (step 4), not on a matrix `Yes`. There is no `upstream-not-5.5`.
- **Priority** - `Major` for a typical crash/assert; `Critical` for a high-impact bug or a regression present for some time; `Blocker` only for a security issue, or for a regression since the last release, that is a bug that was never in any release (check with `git merge-base --is-ancestor <commit> <release tag>` in a full clone). A wrong result is not a `Blocker`, and a plain crash that needs a login is not security related. Never below `Major`.
- **Assignee** - if someone's patch introduced the bug, that person fixes it. Otherwise it is most often the owner of the area. The patch author is the assignee of the ticket that patch was for, the one the "is caused by" link names; confirm the account is active. For the owner of the area, derive the default by the subsystem owning the bug's ROOT cause (the feature fundamentally involved, not the surface symptom). A virtual-column bug goes to the Virtual columns owner even when it surfaces via the optimizer's filesort. A sibling's assignee (from dedup) is only a weak hint, and only if it is TRULY the same bug - do NOT override the map from a loosely-related sibling. Take the user name from the PRE-RESOLVED list at the top of `~/mariadb-qa/skills/_shared/default_assignees.md` - do not re-derive one that is already there. `~/jira` maps that name to the Jira account through `~/.config/mariadb-qa/jira_users.tsv`. For somebody the file does not list, pass the exact display name or the account ID - see the gotcha below. Set with `--assignee <name>`, and surface it (display name + user name) in the overview for signoff. Consult the subsystem-to-assignee map in `~/mariadb-qa/skills/_shared/default_assignees.md` to pre-fill the suggestion.

**Accounts (gotcha).** Jira knows a user by an account ID only; there is no user name. `~/jira` maps the user names of `default_assignees.md` to account IDs through `~/.config/mariadb-qa/jira_users.tsv`. For somebody the map does not list, find the account with the assignable search. It matches the start of a display name, so pick the exact one:

```bash
AUTH="user = \"$(< ~/.config/mariadb-qa/jira.email):$(< ~/.config/mariadb-qa/jira.pat)\""
curl -sS -K <(echo "$AUTH") 'https://mariadb.atlassian.net/rest/api/2/user/assignable/search?project=MDEV&query=<display name>' \
  | jq -r '.[] | "\(.accountId)  \(.displayName)  active=\(.active)"'
```

The account ID is also what JQL (`reporter = <account ID>`), a mention (`[~accountid:<account ID>]`) and comment authorship (`author.accountId`) need. A user name in JQL matches nothing, with no error. `~/jira` turns a `[~name]` mention of a name in the map into the account form. The current user's own account ID: `curl -sS -K <(echo "$AUTH") https://mariadb.atlassian.net/rest/api/2/myself | jq -r .accountId`.
- **Issue type** - `Bug`.

## Step 8 - Assemble the overview and get approval

ALWAYS produce and present the full overview, **irrespective of disposition** - file, comment-on-existing, duplicate (open or closed), refuted, or any no-action outcome all get one. Never skip or shorten it because the verdict is "duplicate, do not file"; a duplicate needs as clear a paper trail (crash/UID, assert+line, trigger, reduced testcase, dedup verdict + evidence chain, matrix, explicit disposition) as a filing, and it is persisted in the dir even when nothing is filed. **Print the overview in the chat reply every time, in the reply shape below.** Do not reference "presented earlier", and do not only persist it to a file. Never paste a testcase, the body, a comment, a tool-emitted block or a `~/jira` command into the reply, and never name a testcase file in it. A pending action on another ticket gets a bullet in words, not its command. The path lines point to the body and the comment files instead, and the approver reads the exact text from there.

Write two files into `<trial-dir>`:

- `log_jira_ticket.body` - the exact Jira description to submit (spliced body from steps 4 + 5 + 6).
- `log_jira_ticket.txt` - the human-review overview:

  ```
  Title       : <synthesized title>
  Project     : MDEV
  Issue type  : Bug
  Priority    : <priority>
  Affects     : <CS v1, v2, ...>
  Affects ES  : <ES v1, v2, ...>
  Fix Version : <v1, v2, ...>   (without the version main builds)
  Components  : <c1, c2>
  Labels      : <l1, l2>
  Assignee    : <Display Name> / <username> (<one-line reason: owning subsystem, or the precedent - e.g. "fixed the identical MDEV-NNNNN">)
  Related     : <https://mariadb.atlassian.net/browse/MDEV-...>, ...   (link as "Relates" - your signoff, step 10)

  Duplicate check (step 3):
    String Scan : <verdict + any MDEV key>
    JQL hits    : <https://mariadb.atlassian.net/browse/MDEV-...   status   resolution   summary> ... (or "none")
    Assessment  : <new | likely dup of https://mariadb.atlassian.net/browse/MDEV-xxxxx (why) | regression of fixed MDEV-xxxxx>

  ----- description (log_jira_ticket.body) -----
  <full body>
  ```

Present the overview in this reply shape (keep identical across sessions), in this order:

1. One line with the bottom line, such as `Ready to file. It is not a duplicate.` It also asks for the approval.
2. Short bullets, 15 words or fewer: ✅ for a check that holds, ⚠️ for a real gap or overlap, 🔵 for what changed since the last reply. The dedup verdict and the related issues go here.
3. The ticket fields in a plain fence, with no language tag, one field per line and the values aligned, always these lines in this order, whatever the disposition. No line wraps: each value stays on one line, however long, and only `Links` has one line per link. No Type line, and no `Line 1`: the `Likely cause:` line stays in the body. `Severity` says in a few words what the bug does to the user, and what it does not do, such as `No crash.` `Priority` is the Jira priority; for a comment on an existing ticket, the priority that ticket has now. The links are full URLs:

   ```
   Title     CHECK TABLE and REPAIR TABLE give "internal error 160" for a row that fits no partition
   Severity  Unclear error. REPAIR cannot fix the row, and REBUILD drops it silently. No crash.
   Priority  Major
   Component Partitioning
   Assignee  <Display Name> / <username> (partitioning; old code)
   Affects   11.4, 11.8, 12.3, 13.1, 13.2, 13.3
   Fix       11.4, 11.8, 12.3, 13.1, 13.2
   ES        11.4, 11.8, 12.3
   Labels    upstream-5.7, upstream-8.0, upstream-9.1
   Links     is part of https://mariadb.atlassian.net/browse/TODO-<n>
             relates to https://mariadb.atlassian.net/browse/MDEV-22164
             relates to https://mariadb.atlassian.net/browse/MDEV-33128
   ```

4. One full absolute path per file that gets posted, with no `cat` in front, in a fence, as the first lines after the fields fence, with no `-` in front: `log_jira_ticket.body` and each comment file, such as `comment_fix.txt`. Never the other files of the dir. Nothing goes between the two fences but one blank line: no question such as "Shall I file?", no label, no testcase.
5. The four-gate block from step 6, with the result of each command as a `#` line under it, always last. Nothing follows it.

Render every referenced MDEV/MENT key (dedup hits, related candidates) as a full clickable `https://mariadb.atlassian.net/browse/<KEY>` URL, not a bare key, so the approver can click through. A comment is named by its full link, `https://mariadb.atlassian.net/browse/<KEY>?focusedCommentId=<id>`, never as "the first comment" or "the comment above". The Assignee line is presented as `Display Name / username (reason)` - the reason in parentheses is the owning subsystem OR the precedent (e.g. "fixed the identical MDEV-NNNNN"; prefer the latter when dedup found a truly-same-path issue, as its assignee/owner is the strongest signal). Never `(none)`, `suggest`, or a `signoff` qualifier; the signoff is the overall approval, not a per-line hedge. After filing, show the new ticket's URL and the link of the fix comment the same way; `~/jira --comment` prints that link. The approval is asked in the bottom line of item 1 and nowhere else, so no "File?" line and no "Files:" label sit between the fences. If ANYTHING changes after a presentation (further reduction, a version/label/component/assignee fix, a testcase or body edit), RE-PRESENT THE FULL overview from scratch, in the whole reply shape above - never just the delta or the fixed line. The approver must always see the entire current report in one place before approving.

**Gate:** explicit user approval.

### Step 8a - Markup lint, before you present (mandatory, mechanical)

Prose rules do not catch themselves. Run this over `log_jira_ticket.body` (and any comment file) and fix every hit BEFORE presenting for approval. A clean run is a gate, not a formality.

Try deleting before rewording. When a sentence reads wrong, cut it and read the paragraph without it. Very often nothing is lost, because the sentence was a lead-in, a framing line or a restatement, and the paragraph is better starting on the fact. Reword only what survives the cut.

```bash
F=<dir>/log_jira_ticket.body
grep -n '\\-' "$F"                          # any \- : allowed ONLY inside a {{..}} span, nowhere else
grep -n '||' "$F"                            # Jira pipe table: never allowed, use {noformat:title=...}
grep -nP '\x{2014}' "$F"                     # em-dash: never allowed
grep -nE '^h[1-6]\.' "$F"                    # Jira header: drop it
awk '/^(\{(code|noformat)|```)/{b=!b; next} !b && /^#/ {print NR": "$0}' "$F"
                                             # prose line opening with #: numbered-list collision
                                             # (skips code blocks, so the #0 lines of a stack)
grep -n 'Please also test any fixes' "$F"    # body only: the line belongs to a comment on a pre-existing bug
head -1 "$F" | grep -v '^Likely cause: '     # body only: the first line is the Likely cause: line
grep -nwE 'uuid|varchar|char|int|bigint|timestamp|datetime|date|time|blob|text|binary|varbinary|decimal|inet4|inet6|select|insert|update|delete|create|alter|drop|table|index|foreign key|primary key|unique' "$F"
                                             # SQL keyword or data type in lowercase: uppercase it
awk '/^(\{(code|noformat)|```)/{b=!b; next} !b && /\((\*[rgby]?|[xyni!?+\/-]|on|off|flag|flagoff)\)|[:;]-?[()PD]|(^|[^\\])\[[^~]/ {print NR": "$0}' "$F"
                                             # outside a code block: an emoticon such as (*) shows as an icon,
                                             # a [ as a link, also in {{..}}: write {{COUNT(\*)}}, {{record\[0\]}}
perl -CSD -ne 'if (/^(\{(code|noformat)|```)/) { $b = !$b; next } next if $b; print "$.: $_" if /(?<![\p{L}\p{N}\\])-(?=[^\s-]).*?(?<=[^\s\\])-(?![\p{L}\p{N}])/' "$F"
                                             # outside a code block: -text- shows as strikethrough, also in {{..}}
                                             # and across spans: {{\--maximum-}} gives -<del>maximum</del>; escape
                                             # the dash that closes it: {{\--maximum\-}}, {{\--mysqld=\--log-bin}}
```

Every one of these must return nothing, except three lines. On the `\-` line every hit must sit inside a `{{..}}` monospace span. On the lowercase-SQL line, uppercase every hit that is prose, a `{{..}}` span or SQL you wrote; leave a hit that sits inside quoted server output, a stack, a source line or the customer's own DDL exactly as it came. A plain English word in prose, such as "the index" or "the table", stays as it is. On the emoticon line, the one hit that may stay is a link you meant, written `[<full link>]`. That is the one rule for the hyphen escape: `\-` only inside `{{..}}`, and only for an issue key (`{{MDEV\-12345}}`), a leading `--` option (`{{\--ssl-crl}}`), or the dash that the strikethrough line finds, which would close a struck span (`{{\--maximum\-}}`). Ordinary prose takes the plain hyphen - `non-default`, `follow-up`, `10.6 - 13.1`, `{{a}} -> {{b}}` - and a bare `MDEV-12345` in prose stays unescaped so Jira links it. See `~/mariadb-qa/skills/_shared/jira_markup.md`.

**Keep the prose short.** The testcase, the output and the diff carry the report, so the prose says only what they do not show. In the body, that is a few short sentences under the output. The fix comment, `comment_fix.txt`, is posted on the new ticket right after the create, so it repeats nothing from the description. It is `AI (<model>, <effort> effort) proposed fix:`, the `{code:cpp}` diff, then four short paragraphs of about 150 words in all:

1. With the patch, the testcase passes, and what the statement does now.
2. The test areas that pass with the patch.
3. The run counts without and with the patch.
4. The version the patch was made and tested on, and the versions it also applies to.

The bracket names the model that developed the fix and its effort level, such as `(Opus 5.5, max effort)`: the model the session runs on, and the effort level in `$CLAUDE_CODE_EFFORT_LEVEL`.

A side effect of the patch goes in too, such as an existing test whose result changes. The other checks, the cases that behave the same with and without the patch, and the full list of suites go in the reply, not on the ticket. No `[~name]` mention and no request to review: a new ticket reaches its assignee through triage.

## Step 9 - Submit

`~/jira` = `~/mariadb-qa/log_jira_ticket.sh`. Do NOT re-read the script to learn its flags - they are fixed and listed here.

**Modes:** default = create; `--whoami` (auth check); `--createmeta -p MDEV -t Bug` (required fields); `--comment KEY` (body via `--description-file <file>`, see the body rule below); `--link KEY --relates OTHER [--link-type Relates] [--reverse]`; `--edit KEY --affects-version X.Y ...` (ADDITIVE version add to an existing issue, never replaces - use mainline X.Y); `--edit KEY --description-file <file>` (replaces the description, see step 4).

**Body rule - a file is always posted with `--description-file`.** `-d` takes the body text itself, so `-d <file>` posts the path as the body. The script refuses a body that is one line or starts with `/`, and names the right flag in the error. `--oneline` overrides, and is only for a body genuinely meant to be a single line. Re-read the `=== Body ===` block it echoes before confirming, and after any post.

**Create flags:** `-p MDEV` / `-t Bug` / `-s "<summary>"` / `--description-file <file>` (Jira wiki markup) / `--affects-version V` (CS Affects, repeatable) / `--es-version V` (Enterprise Affects -> `customfield_10270`, repeatable, SEPARATE from CS) / `--fix-version V` (repeatable) / `-c NAME` (component, repeatable) / `-l NAME` (label, repeatable) / `--priority NAME` / `--assignee USER` (a user name of the map, a display name, or an account ID) / `--dedup-jql <tt URL or JQL>` (repeatable, at least one required) / `--dedup-since <time>` (required) / `--dry-run` / `-y`.

**The dedup runs again at submit.** `~/jira` runs each `--dedup-jql` again right before the create, limited to tickets created since `--dedup-since`. A hit stops the create, and nothing is posted. Pass every search that step 3 read: each `tt` URL verbatim, from every build flavour, and any other search the dedup used. `--dedup-since` is the time those results were read. A stop is new information. Read each ticket it lists, with the step 3.3 gate. When a hit is clearly another bug, do not ask again: move `--dedup-since` to the `Searched at` time that the stop printed, dry-run, submit, and name the hit in the report with one line of reading. Ask the user again only when a hit can be the same bug, or changes the ticket (a duplicate, a link, a field).

**Argument checks:** a flag whose value is missing is rejected by name; two mode flags in one call are rejected; a flag belonging to another mode is rejected, not ignored (`--relates` / `--reverse` / `--link-type` outside `--link`, `--dev-only` outside `--comment`, `--sec-comment` outside create, `--security-bug` outside create and `--edit`).

**Auth:** the API token and email from `$JIRA_PAT` and `$JIRA_EMAIL`, then `~/.config/mariadb-qa/jira.pat` and `jira.email` (already set up). **Output on success:** `Created: MDEV-xxxxx` + URL - relay both. On HTTP error it prints Jira's `errors` block; fix the field and re-run.

**Confirmation - this is the gotcha:** after printing the payload the script reads `Enter` 3x from **`/dev/tty`** (NOT stdin), so it cannot be satisfied by a pipe. In an interactive terminal a human presses Enter 3x. In a non-interactive/agent shell there is no `/dev/tty`, so:
1. First run with `--dry-run` (no auth, no POST; `--link` is the one mode that still reads the link types from the server) and verify the payload (versions, fixVersions, `customfield_10270` ES, components, labels, priority).
2. Then submit with `-y` (skips the tty confirm). The user's explicit in-conversation approval of `log_jira_ticket.txt` (the Step 8 gate) IS the confirmation the tty prompt would otherwise capture - `-y` is correct ONLY after that approval, never before.

```bash
# 1) validate
~/jira -p MDEV -t Bug -s "<title>" --description-file <dir>/log_jira_ticket.body \
  --affects-version <v1> ... --es-version <esv1> ... --fix-version <v1> ... \
  -c "<component>" -l "<label1>" -l "<label2>" --priority "<priority>" --assignee <username> \
  --dedup-since '<step 3 read time>' --dedup-jql '<tt URL 1>' [--dedup-jql '<tt URL 2>' ...] --dry-run
# 2) submit (only after user approval; -y because no /dev/tty in an agent shell)
~/jira -p MDEV -t Bug -s "<title>" --description-file <dir>/log_jira_ticket.body \
  --affects-version <v1> ... --es-version <esv1> ... --fix-version <v1> ... \
  -c "<component>" -l "<label1>" -l "<label2>" --priority "<priority>" --assignee <username> \
  --dedup-since '<step 3 read time>' --dedup-jql '<tt URL 1>' [--dedup-jql '<tt URL 2>' ...] -y
```

Always pass `--assignee <username>` matching the `Assignee` shown in the approved `log_jira_ticket.txt` overview - the sign-off INCLUDES the assignee, so the filing must match it (do NOT file unassigned when an assignee was shown and approved). The username comes from the pre-resolved list in `~/mariadb-qa/skills/_shared/default_assignees.md`; if you resolved it yourself, confirm you took `user/search`'s **`name`** field and not its `key` - they differ for some users and the `key` fails the create.

**Right after the create, post the fix comment**, then the links of step 10. The approval in step 8 covers it, as the overview listed it in the path lines:

```bash
~/jira --comment MDEV-xxxxx --description-file <dir>/comment_fix.txt -y
```

The script prints the link of the new comment. Give it with the ticket link.

## Step 10 - Link related bugs (always propose for signoff)

The dedup (step 3) usually surfaces same-family issues that are NOT strict duplicates (same assert / adjacent code path, different feature). These are RELATED, not dups. ALWAYS propose the related set to the user for signoff first (it appears in the step 8 overview's `Related:` line) - never auto-link. Apply only the signed-off ones via the script (3x-confirm):

```bash
~/jira --link MDEV-xxxxx --relates MDEV-aaaaa --relates MDEV-bbbbb   # type defaults to "Relates"
```

`--link-type` is one of `Blocks`, `Duplicate`, `Issue split`, `PartOf`, `Problem/Incident`, `Relates` (default); the script rejects anything else and prints the list. `Problem/Incident` is the caused-by type (inward "is caused by" / outward "causes"), used to link a bug to the change whose code fails. Use it also when a build from before that change fails the same way; the `regression` labels (step 7) say whether the bug is a regression. Link a change as `Relates` only when the failing code is older than it, and give the older change the `is caused by` link. For example, a bug that fails in the new code of MDEV-NNNNN is caused by MDEV-NNNNN. When a bug seems to come from MDEV-NNNNN but fails in older code from MDEV-MMMMM, it is caused by MDEV-MMMMM and relates to MDEV-NNNNN. For the regression question, a testcase that cannot run on the older build, such as a debug crash point it does not have, proves nothing either way; compare at the crash points both builds have. `--reverse` flips a link to the outward wording. A confirmed duplicate would have been actioned in step 3 (not filed), so here the type is almost always `Relates`.

**A related ticket sometimes needs a short comment, not only a link.** Two shapes come up, and
both are drafted verbatim for signoff alongside the link (never posted on your own):

- **Shared call site.** The new bug and the other ticket meet at one function or one lock.
  Name that point, say what each ticket does there, and state plainly that they are separate
  bugs. Three short paragraphs, no more.
- **A fix in review that does not cover ours.** Where dedup found a ticket whose pending fix
  a reader would assume closes the new bug too - the usual tell is an identical frame set -
  test it: apply that fix to a build and run the new testcase against it. Report the result
  in one paragraph, and say the fix is not expected to close the new bug. Do NOT post this
  without having run it; an untested claim about somebody's fix is worse than silence.

Keep the ticket keys bare so Jira links them; `{{..}}` around a key breaks the link.

**Tracking-TODO link (only where a tracking TODO is actually in play):** where the session is filing under a tracking TODO, link each filed ticket as **part of** it. The key comes from the conversation, or else from a standing tracking TODO in memory. When neither names one, there is no TODO: skip this and do not ask. Use `PartOf` (inward "is part of" / outward "includes"). DIRECTION (counter-intuitive): the script sets `inwardIssue = --link key`, `outwardIssue = --relates`; the issue on `--relates` ends up "is part of" the issue on `--link`. So to get "MDEV is part of TODO" put the **TODO on `--link`** and the **MDEV on `--relates`** (NOT the reverse):

```bash
~/jira --link TODO-NNNN --relates MDEV-xxxxx --link-type PartOf -y   # "MDEV-xxxxx is part of TODO-NNNN"
```

Verify after: `GET /issue/MDEV-xxxxx?fields=issuelinks` - the PartOf link must show `inwardIssue=TODO-NNNN` (if it shows `outwardIssue=TODO-NNNN`, the direction is reversed - delete it via `DELETE /rest/api/2/issueLink/<id>` and recreate with TODO on `--link`).

## Step 11 - Register the bug and clean workdirs

With the `MDEV-xxxxx` key, register so the framework recognises future occurrences, then purge matching trials.

**Check the ticket's security level first.** `eb`, `kb` and `kba` write into the public repo, and a UniqueID tagged with a key names the crash site of that ticket. A ticket at a security level (developer-only) is never registered, whoever filed it. Read the level with the login, `https://mariadb.atlassian.net/rest/api/2/issue/<KEY>?fields=security`. Register the ticket only when that read returns HTTP 200 and `.fields.security` is empty. When the level is set, or the read fails, skip `eb`, `kb` and `kba`, and ask the user. A commit that adds the number of a ticket at a security level is stopped by `hooks/pre-commit`.

**Order matters - registering DELETES the trial dir.** While a `my_cleanup_script` screen runs, `ca` sweeps on a loop, so the moment a UniqueID lands in `kb`/`kba` that screen deletes every matching trial dir, within a minute or two. It takes `log_jira_ticket.txt`, `log_jira_ticket.body`, the reduced `_out` files and the core with it. So BEFORE the `kb`/`kba` step, copy anything you still need out of the trial dir - the two `log_jira_ticket.*` files at minimum, plus the `~/b`/`~/bs` logs if they are not already elsewhere. Keep the copies in your scratchpad; do not invent a new directory under `~/mariadb-qa` or `/data` for them. Never re-read a trial dir after registering, and never point the user at a path inside one.

1. **`eb`** - write the CLI testcase (incl. any `# mysqld options required for replay:` header) to `~/mariadb-qa/BUGS/MDEV-xxxxx.sql`, one unbroken line per statement. `eb` opens that file in vi and runs `git add` on exit, so the staging is `eb`'s own behaviour, not an extra step. vi cannot run unattended, so write the file directly and run the same stage yourself: `cd ~/mariadb-qa/BUGS && git add MDEV-xxxxx.sql` (`git add` is allowed; only `git commit`/`push`/`rm` are denied). Do not write the file and leave it untracked.

   **Every clear CLI testcase already in the ticket goes in the file too.** Read the description AND every comment. Each testcase that is clear enough to run goes in, oldest first, then ONE blank line before ours - so `BUGS/<KEY>.sql` opens with the bug as originally reported and reads in the order the testcases were contributed. Put each one in our customary short format:

   - One statement per line, one unbroken line per statement. No wrapped lines, no blank lines inside a testcase, no indenting, no prose.
   - Each testcase is self-contained: it carries its own setup, so it replays on its own in a fresh instance. Repeat the setup in every block, even when the block above already has it.
   - No remark above a testcase to say what it shows. The SQL is the record.
   - Drop every MTR requirement, even one that is genuinely required for MTR: no `--source include/*.inc`, no `--error`, no `--let`/`--replace_*`, no cleanup `DROP`. The file is a CLI replay file, so an engine guard belongs in the `.test`, never here.
   - An **MTR-only** testcase - one that needs a cluster, or several connections - NEVER goes in as MTR. Strip it to the plain SQL and put one marker line at the top, worded for the real case: `# Requires MTR & Galera; ref bug report for MTR testcase`. The `.test` lives in the ticket, and this file stays SQL.
   - Two exceptions keep what they need: a **multi-threaded** testcase and a **complex replication** testcase stay as they are, because dropping their scaffolding breaks the replay.
   - A **simple replication** testcase needs one marker line at the top instead of the include - `# Requires m/s replication setup` or similar - then the plain SQL.

   For an **error-message** bug (not crash/assert/SAN), append after each testcase variant the observed result: `#CLI: <client-visible error or output>` and `#ERR: <error-log line, or "- (no error)">` (see `~/mariadb-qa/BUGS/MDEV-34936.sql`). Crash/assert/SAN bugs need no `#CLI`/`#ERR`.

   A testcase that needs server options carries the `# mysqld options required for replay:` line directly above it. Automation reads that line, so copy the format exactly, the two spaces after the colon included: `# mysqld options required for replay:  --log_bin` (see `~/mariadb-qa/BUGS/MDEV-25045.sql`).
2. **`kb`** - INSERT each non-SAN crash/error UniqueID into `~/mariadb-qa/known_bugs.strings` **at the correct section, NOT appended at EOF** (the file ENDS with the `###### FIXED BUGS ######` section; appending there hides the entry from the active filters). Placement by class:
   - **crash/assert** UniqueIDs (`SIGSEGV|...` / `<assert>|SIGABRT|...`, pipe-delimited) -> immediately AFTER the `##### CURRENT BUGS (Search key: Mac) #####` header (grep `'Mac'`); newest go right behind that line.
   - **typed error-string** entries -> their own top section, NOT the Mac section: `GOT_ERROR|...` in the GOT_ERROR block, `INNODB_ERROR|...` in the INNODB_ERROR block, `MARIADB_ERROR_CODE|...` in the MARIADB_ERROR_CODE block, `GOT_FATAL_ERROR|...` by the GOT_FATAL line.

   One per line; `## MDEV-xxxxx` marker **column-aligned so `##` starts at char 176** (pad the UniqueID to width 175; if >=175 chars use a single space before `##`). No leading `#` (that marks a fixed/filtered entry); the parser keys on `## MDEV-`. (NB: `UID` is a readonly shell var - use another name.)

   **Registering is not a question.** Do it without asking, for the UniqueID your own run produced, and do it even when that string is already in the file under another key. Each bug gets its own line, carrying its own key; never join two keys on one marker. Stay on the bug you are working on: registering is not a reason to touch another ticket's entries. Say what you added.

   Anchor the insert on a line number you looked up, not on a `grep` pattern: some of these strings appear twice in the file, so a pattern anchor inserts twice and the count check then aborts the swap.

   `known_bugs.strings` / `.SAN` are load-bearing framework files - edit them with CARE and STABILITY: always back up, generate into a SEPARATE file, VERIFY, and swap only on pass. Never blind `>>` append, never edit in place. These files are git-tracked, so the definitive final check is **`git diff known_bugs.strings`** (or `.SAN`): confirm the diff is EXACTLY the intended change - only added (`+`) lines for an insert, or matched `-`/`+` lines at the old/new spots for a relocation - and nothing else moved or reformatted. If `git diff` shows anything unexpected, restore from the backup and retry.

   ```bash
   U='<UniqueID>'; F=~/mariadb-qa/known_bugs.strings
   cp "$F" "$F.bak.$$"                                     # 1) back up first
   if [ ${#U} -lt 175 ]; then L=$(printf '%-175s## MDEV-xxxxx' "$U"); else L="$U ## MDEV-xxxxx"; fi
   # 2) build the new file FROM THE BACKUP into a new name (crash/assert -> after the Mac header;
   #    for a typed-error entry change the anchor to the GOT_ERROR / INNODB_ERROR / MARIADB_ERROR_CODE block)
   awk -v l="$L" '{print} /##### CURRENT BUGS \(Search key: Mac\) #####/{print l}' "$F.bak.$$" > "$F.new.$$"
   # 3) VERIFY before swap: exactly +1 line, nothing removed/changed, entry present
   ok=1
   [ "$(wc -l <"$F.new.$$")" -eq "$(( $(wc -l <"$F.bak.$$") + 1 ))" ] || ok=0
   diff <(sort "$F.bak.$$") <(sort "$F.new.$$") | grep -q '^< ' && ok=0   # any removed/changed line -> abort
   grep -qF "$L" "$F.new.$$" || ok=0
   # 4) swap ONLY on pass; else leave F untouched and keep .new for inspection
   if [ "$ok" = 1 ]; then mv "$F.new.$$" "$F"; echo "OK: inserted"; else echo "ABORT: verify failed; $F unchanged"; fi
   ```
3. **`kba`** - INSERT each SAN UniqueID (`ASAN|...` / `UBSAN|...` / `MSAN|...`) into `~/mariadb-qa/known_bugs.strings.SAN` AFTER its own `##### CURRENT BUGS (Search key: Mac) #####` header (same anchor, same column-176 `##` alignment; `F=~/mariadb-qa/known_bugs.strings.SAN`), NEVER at EOF (its tail is the FIXED BUGS section too). Use kb and/or kba per which UniqueID classes the bug produced.
4. **`ca`** - clean all workdirs of now-known trials (after kb/kba). **Check for the cleanup script FIRST:**

   ```bash
   screen -ls | grep -i my_cleanup_script     # e.g. 3267216.my_cleanup_script  (Detached)
   ```

   A running `my_cleanup_script` screen already sweeps the workdirs on a loop, so it picks up the entries you just added to `kb`/`kba` by itself. When that screen is there, `ca` is automatic - do NOT start a second sweep, and report it as covered by the cleanup script. Only when no such screen is running, start one yourself:

   ```bash
   # start the screen bare, then type the command into it ("smart start"):
   screen -dmS clean_all
   screen -S clean_all -X stuff $'ca; exit\n'
   # `stuff` injects the keystrokes as if typed at that screen's prompt. The trailing
   # `exit` reaps the screen once the sweep finishes, so no idle screen is left behind.
   # Passing the command on the screen command line (screen -dmS X bash -c '...clean_all')
   # is refused by the permission classifier; the two-step form is the one that runs.
   ```

**Gate:** `eb` file written AND `git add`ed, `kb` and/or `kba` updated (with the `## MDEV` marker column-aligned - see below), and the trials cleaned - either by the running `my_cleanup_script` screen or by a sweep you started. Surface the staged `BUGS/MDEV-xxxxx.sql` and the modified `known_bugs.strings`/`.SAN` for the user to commit - never `git commit`/`push` yourself.

## End-of-turn report (tickboxes)

Status icons per `~/mariadb-qa/skills/_shared/tickbox_icons.md` (full set: 🟢 🟡 🟠 🔴 🔵 ✅ ❌ ⚠️ ⚖️ ⏳) - pick the icon matching each step's real outcome. The list below is the all-done path.

```
✅ most-reduced testcase selected + gated
✅ hand-reduced + tcp, repro re-verified (UniqueID <...>)
✅ dedup early (String Scan + frame + assert searches) -> new | dup-menu shown
✅ ~/b report generated (+ ~/bs / ~/br as applicable)
✅ SAN stack and Setup spliced into body  (or: no SAN issue)
✅ MTR testcase verified + folded in (or: CLI/MTR compatible)
✅ fix built, the four gates pass, comment_fix.txt drafted
✅ Affects/Fix/components/labels/priority derived + validated
✅ related issues captured + proposed for signoff (step 10)
✅ log_jira_ticket.txt written, approval requested
⏳ submit pending approval   (or: ✅ filed MDEV-xxxxx <url>, fix comment <comment link>)
   then: ✅ related links applied, eb + kb/kba registered, trials cleaned (my_cleanup_script, or a sweep started)
```

## Related

- `~/mariadb-qa/log_jira_ticket.sh` - the filing/commenting script (API token auth, 3x confirm).
- Jira wiki markup: `~/mariadb-qa/skills/_shared/jira_markup.md`. MTR craft: the `mtr_testcase` skill.
