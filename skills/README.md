# mariadb-qa skills

Claude Code skills used in day-to-day MariaDB QA work. Each skill is a directory with a
`SKILL.md` (name, description, and procedure). Claude Code loads a skill on demand when a
task matches its description.

## Skills

- `bug-fix-post` - turn an existing MDEV/MENT ticket into a proven `fix.diff`: reproduce every
  testcase, find the root cause, patch a `/tmp` copy, pass the four original/fixed/diff/base
  gates, and post the fix comment after approval.
- `build-fix-diff` - in a `/tmp` copy of the source tree, iterate a candidate fix (edit,
  light patched build, run) and capture it as `fix.diff`.
- `build-scripts-version-updates` - when trunk moves to a new version, add the new versions to the
  clone and build scripts in the same form as before, prove the edits with a dry run that clones
  and builds nothing, then copy the tested files into place.
- `claude-basedir-fix-copy-setup` - copy a built `/test` basedir to `/tmp` and re-bake the
  path-baked helpers so the copy runs as a standalone server without touching the original.
  An MTR run needs no copy: `../claude/claude_mtr_run.sh` runs it in the `/test` build.
- `claude-code` - how to get authoritative Claude Code information and how to run Claude
  Code headless (for example from cron).
- `email` - send a plain-text email from this box via direct-to-MX SMTP, no local MTA or
  credentials.
- [UPCOMING] `implicit-state-machines` - find the state that a code base keeps in scattered flags,
  status fields and marker files, model the complex machines in TLA+ and check them with TLC, 
  sweep a kill, a crash, an error or a racing statement over each DEBUG_SYNC point or DBUG keyword
  of the server, hold a replica thread at each point while the replica stops, crashes, kills that
  thread or runs a racing statement, and prove each finding with a testcase, etc.
- `jira-comment` - draft a short Jira comment for a MariaDB ticket, in Jira wiki markup for
  posting through `~/jira`, or in markdown for a paste in the Jira editor.
- `jira-ticket` - file a reduced pquery trial as a public MariaDB bug: reduce further,
  dedup against Jira, generate the report, craft the MTR testcase, derive the fields, and
  file after approval, with an optional fix, proven by the four original/fixed/diff/base gates.
- `loop-screens-cleanup` - sweep the reducer screens and end the finished ones, reaping
  each ended trial's processes and its `/dev/shm` workdir; leave screens still reducing.
- `mtr-failure-create-bug` - pull an MTR test's buildbot failure history, filter by similarity to a
  reference failure text and to real release branches, dedup-check Jira, and
  file the MDEV bug after approval.
- `mtr_matrix_claude` - run one `.test` against every build `gendirs.sh` lists (plain, `SAN`,
  `MSAN`, `TSAN`, `VAL`, `GAL`, `MDEV`, `ALL`) in parallel and write a Bug Detection Matrix.
  Sweeps run side by side, from any number of sessions.
- `mtr_testcase` - craft and verify a `.test` from a CLI/pquery repro of any bug class: engine
  guards, `--error` coverage, reverse-gating with `--die`, and run-in-place verification.
- `qa-build` - build durable MariaDB basedirs in `/test` from a source tree (`ba`/`bas`/`bam`/`bat`
  = opt+dbg, UBASAN, MSAN, TSAN); feature/ticket trees get the `MDEV-..._`/`MENT-..._` rename.
- `verify-fix` - end-to-end fix verification: draft the diff, build the fix, run the test
  on it and on each affected version with no basedir copies, record the results.

## Shared and support files

- `_shared/jira_markup.md` - Jira markup rules shared by the Jira-bound skills.
- `_shared/tickbox_icons.md` - status-icon set for work summaries and status reports.
- `_shared/default_assignees.md` - subsystem-to-assignee map for bug filing: MDEV, MENT, MCOL, MXS and the connectors.
- `_check/public_safety_scan.sh` - blocks generic secrets and private paths from reaching
  this public repo. `linkit` wires it in via the repo's `hooks/` dir (`core.hooksPath`):
  `pre-commit` scans the staged files, `pre-push` re-scans the files in the commits being
  pushed. Run it by hand with `bash skills/_check/public_safety_scan.sh` (staged files) or
  pass paths. Private, box-specific patterns belong in
  `~/.config/mariadb-qa/public_safety_denylist` (seeded by `linkit`, never committed).
- `../claude/writing/` - writing setup kit for colleagues: rules, voice profile, installer.
- `../claude/session_meter/` - session meter for Claude Code: a 0 to 100 friction score in
  the status bar, with an optional prompt hook.
- `../claude_statusline_standalone_install.md` - installs the Claude Code status bar and the
  session meter without the rest of the framework.

## Install

Place this repo at `~/mariadb-qa` - the framework tooling and the skills' cross-references
assume that location. Run `~/mariadb-qa/linkit`: when `~/.claude` exists it symlinks every
skill directory here (each directory with a `SKILL.md`) into `~/.claude/skills/`, where
Claude Code discovers personal skills, and it prunes broken links from renamed or removed
skills. It never touches skill directories it does not manage. Rerun `linkit` after adding
a skill.

`_shared` and `_check` are not skills (no `SKILL.md`), so `linkit` skips them; skills read
them from their repo path (`~/mariadb-qa/skills/_shared/...`).

## Prerequisites

The build, test, and reducer skills (`qa-build`, `verify-fix`, `build-fix-diff`,
`claude-basedir-fix-copy-setup`, `mtr_testcase`, `loop-screens-cleanup`, `jira-ticket`,
`bug-fix-post`, `build-scripts-version-updates`) assume the mariadb-qa framework is installed:

- source trees under `/test/<ver>` and built basedirs under `/test/`,
- `~/st` (`startup.sh`) to bake the per-basedir helpers,
- `build_mdpsms_*.sh` build scripts and the `ba` / `bas` / `bam` / `bat` bashrc aliases,
- `gendirs.sh` to enumerate basedirs,
- `/data/TARS` for tarball storage,
- the reducer stack (`reducercpp`, `/test/loop_screens*`, `~/sr`, `/data/<workdir>` trials) for
  `loop-screens-cleanup`,
- the full-history clones under `/test/git-bisect/<ver>` for `bug-fix-post`,
- an Atlassian API token and email for mariadb.atlassian.net, for `jira-ticket`,
  `bug-fix-post` and `mtr-failure-create-bug` (`~/jira --login` stores them in
  `~/.config/mariadb-qa/jira.pat` and `jira.email`; each skill explains how to get one).

The `email`, `claude-code`, and `jira-comment` skills are standalone and need none of the
above. `mtr-failure-create-bug` only needs the Jira login above and Python 3 (stdlib only) - it does
not need a `/test` build tree.
