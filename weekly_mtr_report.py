#!/usr/bin/env python3
"""weekly_mtr_report.py - weekly MTR failure report for the MariaDB buildbot, meant to run from cron.

It does the same job as the cloud routine "Weekly MTR failure report (galera)", without an AI step,
so it needs no Claude login. Jira needs the email and API token that ~/jira --login stores in ~/.config/mariadb-qa
(or JIRA_EMAIL and JIRA_PAT):
  1. Runs build_mtr_test_failures_report.py for the suite groups (--suite-groups, comma separated) over the
     7 UTC days before today. Every job has a label (--label); the run date (UTC) names the report folder
     REPORT_ROOT/<label>/<run date>/.
  2. For every ranked test (top_fail_tests_all_suites + not_merged_to_all_yet) it works out the failures
     per release branch, the last commit per branch, the top builders, the dominant failure text and a
     builder verdict (every failure on one builder = likely builder/environment problem).
  3. Looks every test up in Jira (read-only, exact-phrase JQL; a test named after
     its own MDEV is fetched by key) and sorts it into "needs a bug", "fixed in Jira but still failing",
     "fixed in Jira, failed only before the fix reached the branch" or "known, open MDEV". A ticket whose title
     names this very test (suite.test, or the bare test name, as in "Galera test failure on
     galera_toi_definer_check"; not galera_wan_restart_sst for galera_wan) is the link only when its text holds the
     failure line; a namesake about another failure is listed as "only mentioned", and an open ticket of another test
     with the same failure line only as a hint. A closed ticket is a link only through its fix, see below. When
     the failures follow a rarely mentioned builder platform (all on Fedora 45 and Ubuntu 26.10 builders) the
     platform is looked up too, for a ticket fixed shortly before the failures began that still fails on its
     fix branches. For such a fixed ticket, and for a recently fixed one whose text holds the failure line, GitHub
     says which release branches have the fix and which pull request brought it: Jira's Fix Version/s are filled in
     for every branch the fix is meant for, merged or not. A fix that has still to reach a branch the test fails
     on reads "Fix (PR #6251, closed MDEV-42493) not merged up fully to 11.8, 12.3, 13.2, main", and the test is
     listed under "fixed in Jira but still failing", not under "needs a bug".
     GitHub also says which of the failing builds had the fix. A failure dated after the ticket was resolved is
     "still failing after the fix" only when its build's commit contains the fix commit (compare: ahead or
     identical): a fix reaches a branch by a merge-up, often days after the ticket is closed, so a failure on a
     build without it is "failed before the fix reached the branch" (the branch has it now) or "failing on a
     branch that does not have the fix yet" (the merge-up is still to come).
     A fixed ticket found by its title is dropped when a failing build has its fix: it explains nothing, and the test
     needs a bug. So is a fix that the pull script lists as not merged everywhere (not_merged_to_all_yet): the test is
     then known only by an open ticket of its own, and the report says which branches fail with the fix in.
     For a test named after its own MDEV (galera.MDEV-40727) the fix that counts is that of the Closed/Fixed ticket whose
     text holds the failure line, the one resolved last: the test's own ticket, a follow-up found by the test name, or a
     Closed ticket that the own ticket relates to (a follow-up filed after the own fix, for a result file that went stale
     in a merge-up say, has a fix of its own). Only when no ticket holds the line is it the own ticket's fix.
     GitHub gives anonymous clients 60 requests an hour; set GITHUB_TOKEN (or GH_TOKEN) in the crontab to lift it.
  4. Writes report.md and report.html, and the rows of every failing run (gzipped), to the run folder. The
     report opens with a "Single-slide summary": the top SLIDE_TESTS tests as plain lines to paste onto a slide.
  5. Emails RECIPIENT the report: report.html is the HTML body of the email and the plain-text part holds the
     report location and a short headline. When a step failed a failure notice is sent instead.
Nothing is written to Jira, GitHub or this repository.

Cron (the system timezone of qa-susil-1 is UTC, so 02:15 is 07:45 IST): galera on Mondays, replication on Fridays
  15 2 * * 1  /usr/bin/python3 /home/susil_behera/mariadb-qa/weekly_mtr_report.py --label galera --suite-groups 'galera.*' >> /home/susil_behera/mtr-weekly-reports/galera/cron.log 2>&1
  15 2 * * 5  /usr/bin/python3 /home/susil_behera/mariadb-qa/weekly_mtr_report.py --label replication --suite-groups 'rpl.*,binlog.*,binlog_encryption.*,multi_source.*' >> /home/susil_behera/mtr-weekly-reports/replication/cron.log 2>&1

Usage: weekly_mtr_report.py [--label NAME] [--suite-groups LIST] [--no-email] [--reuse-dir DIR]
                            [--from-date D] [--until-date D] [--report-root DIR]
  --label         job name, used for the report folder, the lock and the email subject (default galera)
  --suite-groups  comma separated --test-name filters of the pull script (default 'galera.*')
  --no-email      build the report, print the alert instead of sending it
  --reuse-dir     analyse a finished pull in DIR (stdout_1.txt, stderr_1.txt and the rows json) instead of pulling
"""

from __future__ import annotations

import argparse
import fcntl
import gzip
import html
import importlib.util
import json
import re
import shutil
import socket
import subprocess
import sys
import time
import traceback
from bisect import bisect_left
from collections import Counter
from datetime import datetime, timedelta, timezone
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen

# ---------------------------------------------------------------------------------------------
# User-configurable
# ---------------------------------------------------------------------------------------------
REPORT_ROOT = Path.home() / "mtr-weekly-reports"
# Defaults of --label and --suite-groups; the cron lines pass both explicitly
LABEL = "galera"
SUITE_GROUPS = ["galera.*"]
RECIPIENT = "susil.behera@mariadb.com"
EMAIL_SCRIPT = Path.home() / ".claude" / "skills" / "email" / "send_email.py"
# The galera.* pull took 54 minutes on 2026-10-26 (rows in under a minute, then the per-branch and GitHub lookups);
# the replication job pulls four suites, so allow 4 hours
PULL_TIMEOUT_SECONDS = 240 * 60
WINDOW_DAYS = 7
TOP_BUILDERS = 3
# Tests listed in the single-slide summary at the top of the report
SLIDE_TESTS = 10
JIRA_URL = "https://mariadb.atlassian.net"
JIRA_SLEEP_SECONDS = 1.0
# A test whose failures sit (nearly) all on a few platforms, e.g. the new Fedora 45 and Ubuntu 26.10 builders, is also
# looked up by platform: PLATFORM_SHARE of its failures must sit on at most PLATFORM_MAX platforms, the ticket must have
# been fixed no more than PLATFORM_FIX_DAYS before the first failure of the test, and no more than PLATFORM_MAX_HITS
# tickets may mention the platform (a phrase like Debian 12 or Ubuntu 22.04 is in hundreds and points at nothing)
PLATFORM_SHARE = 0.9
PLATFORM_MAX = 3
PLATFORM_FIX_DAYS = 60
PLATFORM_MAX_HITS = 10
# A closed ticket whose text holds the failure line is a link only when its fix explains the failures: a merge-up has not reached a
# failing branch yet, or the failing builds are older than the fix. GitHub is asked for that when the ticket was resolved no more than
# this many days before the first failure of the test in the window (a merge-up takes days, rarely weeks: the pull script's own
# look-back is 120). An older fix is left alone, as each ticket costs GitHub requests: one to find the fix commit, one per branch and
# one per failing commit (and one for its pull request when it is not merged everywhere)
UNMERGED_FIX_DAYS = 60
# GitHub failures (a quota spent counts at once; a fix commit that is simply not there does not count) after which the
# run stops asking which branches have a fix
GIT_MAX_FAILURES = 2
# The failing builds of a fixed ticket are compared with its fix commit, one GitHub request per different commit (the
# answers are kept for the run, so a commit that ten tests failed on costs one). With more commits than this they are
# not compared, and the failures keep Jira's wording
GIT_MAX_COMMIT_CHECKS = 40
# A test named after its own MDEV (galera.MDEV-40727) also looks at the closed tickets that its own ticket relates to, as a
# follow-up of the test is filed as an MDEV of its own and linked to it. At most this many linked tickets are read per test
LINKED_MAX = 5

# ---------------------------------------------------------------------------------------------
# Internal, do not change
# ---------------------------------------------------------------------------------------------
REPO = Path(__file__).resolve().parent
PULL_SCRIPT = REPO / "build_mtr_test_failures_report.py"
POOLED_MARKER = "Top failing tests pooled across every suite fetched in this run"
VERSION_REGEX = re.compile(r"^(((10|11|12|13)\.\d+)|main)$")
FIX_VERSION_REGEX = re.compile(r"^(\d+\.\d+)(?:\.\d+)?$")
KEY_IN_NAME_REGEX = re.compile(r"(?i)(?:^|[._])mdev[-_](\d+)")
# Builder names read <arch>-<os>-<version>[-<flavour>]: amd64-fedora-45, aarch64-ubuntu-2610, x86-debian-12-fulltest
BUILDER_PLATFORM_REGEX = re.compile(r"^(?:amd64|aarch64|ppc64le|s390x|x86)-(fedora|ubuntu|debian|rhel|freebsd|centos|almalinux|rocky|opensuse|alpine)-(\d+)\b")
PLATFORM_NAMES = {"rhel": "RHEL", "freebsd": "FreeBSD", "almalinux": "AlmaLinux", "opensuse": "openSUSE"}
JIRA_FIELDS = "summary,status,resolution,resolutiondate,created,fixVersions,issuelinks"
# MTR framing that says nothing about what failed; never used as a search fragment
GENERIC_FRAGMENTS = {
    "result length mismatch",
    "result content mismatch",
    "mysqltest failed but provided no output",
}
WORKER_REGEX = re.compile(r"\bw\d+\b")
TIME_REGEX = re.compile(r"\d{4}-\d\d-\d\d[ T]\d\d:\d\d:\d\d(?:\.\d+)?(?:Z| ?[+-]\d{4})?")
FRAMING_REGEX = re.compile(
    r"^(?:\S+\s+(?:'[^']+'\s+)?wN\s+\[\s*[\w-]+\s*\]|\s*Test ended at|CURRENT_TEST:|--- |\+\+\+ |@@ )"
)
RUN_LOG: Path | None = None
# platform -> (tickets that mention it, those that are Closed/Fixed); the same platform comes up for every test of a
# platform-wide failure, so each question goes to Jira once per run
PLATFORM_TICKETS: dict[str, tuple[int, list[dict]]] = {}
# The pull script as a module (its GitHub helpers), loaded on first use; and why GitHub is not asked any more this run
PULL_MODULE = None
GIT_BLOCKED = ""
GIT_FAILURES = 0
# Said after a 'still failing after the fix' that rests on the dates alone: GitHub could not compare all failing builds with the fix commit
UNCHECKED = "the failing builds were not all compared with the fix commit"


class StepError(Exception):
    """A step of the run failed in a way that deserves a failure notice."""


class JiraError(Exception):
    """A Jira lookup failed (HTTP error, timeout, bad JSON)."""


class GitError(Exception):
    """The branches that have a fix could not be worked out (no fix commit found, no Fix Version/s branch)."""


def log(message: str) -> None:
    line = f"{datetime.now(timezone.utc):%Y-%m-%dT%H:%M:%SZ} {message}"
    print(line, flush=True)
    if RUN_LOG is not None:
        with open(RUN_LOG, "a", encoding="utf-8") as handle:
            handle.write(line + "\n")


def parse_time(text: str) -> datetime:
    """Buildbot rows ('2026-10-19T08:32:44Z') and Jira ('2024-07-26T10:33:12.000+0000') as aware datetimes."""
    text = text.strip()
    for fmt in ("%Y-%m-%dT%H:%M:%SZ", "%Y-%m-%dT%H:%M:%S.%f%z", "%Y-%m-%dT%H:%M:%S%z"):
        try:
            value = datetime.strptime(text, fmt)
        except ValueError:
            continue
        return value if value.tzinfo else value.replace(tzinfo=timezone.utc)
    raise ValueError(f"unparsable time {text!r}")


# ---------------------------------------------------------------------------------------------
# Failure text helpers
# ---------------------------------------------------------------------------------------------
def mask(text: str) -> str:
    """Worker ids and timestamps replaced, so the same failure reads the same on every run."""
    return TIME_REGEX.sub("<time>", WORKER_REGEX.sub("wN", text or ""))


def changed_or_content_lines(text: str) -> list[str]:
    """The changed lines of a result diff; for any other failure the lines that are not MTR framing."""
    lines = [l.rstrip() for l in (text or "").splitlines() if l.strip()]
    changed = [l.strip() for l in lines if l.startswith(("+", "-")) and not l.startswith(("+++", "---"))]
    if changed:
        return changed
    content = [l.strip() for l in lines if not FRAMING_REGEX.match(l)]
    return content or [l.strip() for l in lines[:1]]


def excerpt(text: str, limit: int = 120) -> str:
    joined = " / ".join(changed_or_content_lines(text)[:2])
    joined = re.sub(r"\s+", " ", joined).strip()
    return joined if len(joined) <= limit else joined[: limit - 3] + "..."


def dominant_text(rows: list[dict]) -> str:
    """The masked failure text that most of the runs show; runs with the same excerpt count as the same failure."""
    texts = [mask(r["failure_text"]) for r in rows if r.get("failure_text")]
    common = Counter(excerpt(t) for t in texts).most_common(1)
    return next(t for t in texts if excerpt(t) == common[0][0]) if common else ""


def fragment(text: str) -> str | None:
    """A short distinctive line without paths, numbers or timestamps (an error message), else None."""
    for line in changed_or_content_lines(text):
        if line.startswith(("+", "-")):
            continue
        if not 12 <= len(line) <= 90 or line.lower() in GENERIC_FRAGMENTS:
            continue
        if re.fullmatch(r"[A-Za-z _.:'()-]+", line):
            return line
    return None


# ---------------------------------------------------------------------------------------------
# Pull and parse
# ---------------------------------------------------------------------------------------------
def run_pull(run_dir: Path, from_date: str, until_date: str) -> None:
    command = [
        sys.executable, str(PULL_SCRIPT),
        "--test-name", ",".join(SUITE_GROUPS),
        "--from-date", from_date, "--until-date", until_date,
        "--format", "json",
    ]
    log("pull: " + " ".join(command))
    with open(run_dir / "pull_stdout.txt", "w") as out, open(run_dir / "pull_stderr.txt", "w") as err:
        try:
            done = subprocess.run(command, cwd=run_dir, stdout=out, stderr=err, timeout=PULL_TIMEOUT_SECONDS)
        except subprocess.TimeoutExpired:
            raise StepError(f"the report script did not finish within {PULL_TIMEOUT_SECONDS // 60} minutes")
    if done.returncode != 0:
        raise StepError(f"the report script exited with code {done.returncode}")


def parse_pooled(stdout_text: str) -> dict:
    marker = stdout_text.find(POOLED_MARKER)
    if marker < 0:
        raise StepError("the report script output has no pooled summary (the run failed or was cut short)")
    start = stdout_text.find("{", marker)
    if start < 0:
        raise StepError("the pooled summary has no JSON object")
    try:
        pooled, _ = json.JSONDecoder().raw_decode(stdout_text[start:])
    except ValueError as exc:
        raise StepError(f"the pooled summary is not valid JSON: {exc}")
    return pooled


def load_rows(run_dir: Path) -> list[dict]:
    rows: list[dict] = []
    for path in sorted(run_dir.glob("test_failures_*.json")):
        with open(path, encoding="utf-8") as handle:
            rows += json.load(handle)
    return rows


def compress_rows(run_dir: Path) -> list[str]:
    names = []
    for path in sorted(run_dir.glob("test_failures_*.json")):
        target = path.with_name("rows_" + path.name[len("test_failures_"):] + ".gz")
        with open(path, "rb") as src, gzip.open(target, "wb") as dst:
            shutil.copyfileobj(src, dst)
        path.unlink()
        names.append(target.name)
    return names


# ---------------------------------------------------------------------------------------------
# Per-test analysis (no network)
# ---------------------------------------------------------------------------------------------
def builder_platform(name: str) -> str | None:
    """The platform the way a ticket writes it: 'Fedora 45' for amd64-fedora-45, 'Ubuntu 26.10' for aarch64-ubuntu-2610."""
    match = BUILDER_PLATFORM_REGEX.match(name)
    if not match:
        return None
    distro, version = match.groups()
    if distro == "ubuntu" and len(version) == 4:
        version = f"{version[:2]}.{version[2:]}"
    return f"{PLATFORM_NAMES.get(distro, distro.capitalize())} {version}"


def failing_platforms(builders: Counter) -> list[str]:
    """The few platforms that hold PLATFORM_SHARE of the failures; none when they are spread wider or on unnamed builders."""
    total = sum(builders.values())
    per_platform: Counter = Counter()
    for name, count in builders.items():
        per_platform[builder_platform(name)] += count
    chosen, covered = [], 0
    for platform, count in per_platform.most_common(PLATFORM_MAX):
        if platform is None:
            return []
        chosen.append(platform)
        covered += count
        if covered >= PLATFORM_SHARE * total:
            return chosen
    return []


def analyse(entry: dict, rows_by_test: dict[str, list[dict]]) -> dict:
    test = entry["test_name"]
    release = [r for r in rows_by_test.get(test, []) if VERSION_REGEX.match(r["branch"])]
    per_branch = Counter(r["branch"] for r in release)
    last: dict[str, tuple[str, str]] = {}
    for row in sorted(release, key=lambda r: r["dt"]):
        last[row["branch"]] = (row["commit"], row["dt"])
    builders = Counter(r["builder_name"] for r in release)
    busiest = per_branch.most_common(1)[0][0] if per_branch else None
    text = ""
    if busiest:
        records = ((entry.get("branches") or {}).get(busiest) or {}).get("distinct_failure_texts") or []
        if records:
            text = records[0].get("failure_text") or ""
    if not text:
        texts = Counter(r.get("failure_text") or "" for r in release if r.get("failure_text"))
        text = texts.most_common(1)[0][0] if texts else ""
    text = mask(text)
    top = ", ".join(f"{name} ({count})" for name, count in builders.most_common(TOP_BUILDERS))
    if len(builders) == 1:
        verdict = (f"every failure ({sum(builders.values())}) comes from {next(iter(builders))}: "
                   "a likely builder or environment problem, not a code regression")
    elif builders:
        verdict = (f"{len(builders)} builders and {len(per_branch)} branch(es) fail ({top}): "
                   "points at the test or the branch, not at one builder")
    else:
        verdict = "no release-branch rows in the pulled data"
    return {
        "test": test,
        "failures": entry.get("fail_count", len(release)),
        "release_rows": len(release),
        "per_branch": per_branch,
        "last": last,
        "builders": builders,
        "top_builders": top,
        "platforms": failing_platforms(builders),
        "onset": min((parse_time(r["dt"]) for r in release), default=None),
        "text": text,
        "excerpt": excerpt(text),
        "verdict": verdict,
        "entry": entry,
        "not_merged": None,
        "past_fix": None,
        "jira": None,
    }


# ---------------------------------------------------------------------------------------------
# Jira (read-only)
# ---------------------------------------------------------------------------------------------
def jira_json(path: str, params: dict | None = None, body: dict | None = None) -> dict:
    """A GET, or a POST of body as JSON, with the Jira login of the pull script."""
    url = JIRA_URL + path + ("?" + urlencode(params) if params else "")
    try:
        auth = pull_module().jira_auth()
    except RuntimeError as exc:
        raise JiraError(str(exc))
    request = Request(url, data=json.dumps(body).encode() if body else None,
                      headers={"Accept": "application/json", "Content-Type": "application/json", "User-Agent": "weekly-mtr-report", **auth})
    for attempt in range(3):
        try:
            with urlopen(request, timeout=60) as response:
                return json.load(response)
        except HTTPError as exc:
            if exc.code in (429, 500, 502, 503, 504) and attempt < 2:
                time.sleep(5 * (attempt + 1))
                continue
            raise JiraError(f"HTTP {exc.code} for {path}")
        except (URLError, TimeoutError, ValueError, OSError) as exc:
            if attempt < 2:
                time.sleep(5 * (attempt + 1))
                continue
            raise JiraError(f"{type(exc).__name__} for {path}: {exc}")
    raise JiraError(f"no answer for {path}")


def issue_row(issue: dict) -> dict:
    fields = issue.get("fields") or {}
    links = []
    for link in fields.get("issuelinks") or []:
        direction = "outward" if "outwardIssue" in link else "inward"
        other = link.get(direction + "Issue") or {}
        # Jira gives the status of the linked ticket in the link: a closed one can be told from an open one without a request
        status = ((other.get("fields") or {}).get("status") or {}).get("name", "")
        links.append({"type": (link.get("type") or {}).get("name", ""), "direction": direction, "key": other.get("key", ""), "status": status})
    return {
        "key": issue["key"],
        "summary": fields.get("summary") or "",
        "status": (fields.get("status") or {}).get("name") or "?",
        "resolution": (fields.get("resolution") or {}).get("name") or "",
        "resolutiondate": fields.get("resolutiondate") or "",
        "created": fields.get("created") or "",
        "fixversions": [v["name"] for v in fields.get("fixVersions") or []],
        "links": links,
        "via": "",
        "dup_of": "",
        "same_failure": None,
    }


def jira_search(term: str) -> list[dict]:
    # The escaped inner quotes make JQL match the exact phrase; without them it ORs the tokens
    jql = 'project = MDEV AND text ~ "\\"%s\\"" ORDER BY created DESC' % term
    data = jira_json("/rest/api/2/search/jql", {"jql": jql, "fields": JIRA_FIELDS, "maxResults": 20})
    return [issue_row(i) for i in data.get("issues", [])]


def jira_issue(key: str, fields: str = JIRA_FIELDS) -> dict:
    return jira_json(f"/rest/api/2/issue/{key}", {"fields": fields})


def follow_duplicates(row: dict) -> dict:
    """A match that was closed as a Duplicate is reported as the ticket it duplicates."""
    for _ in range(3):
        if row["resolution"] != "Duplicate":
            break
        originals = [l["key"] for l in row["links"] if l["type"] == "Duplicate" and l["direction"] == "outward" and l["key"]]
        if not originals:
            break
        time.sleep(JIRA_SLEEP_SECONDS)
        original = issue_row(jira_issue(originals[0]))
        original["dup_of"] = row["key"]
        original["via"] = row["via"]
        row = original
    return row


def after_fix_rows(ticket: dict, release_rows: list[dict], above_origin: bool = False, any_date: bool = False) -> list[dict]:
    """The failing runs dated after a Closed/Fixed ticket was resolved, on a Fix Version/s branch. With above_origin also on
    every branch above the oldest of those, main included: a fix is merged up into them, and Jira does not list them.
    The date alone does not make a failure one 'after the fix': a fix reaches a branch by a merge-up, often days after the
    ticket is closed, so the build of the run has to be checked for the fix (split_by_fix). any_date returns the earlier runs
    too: a test that was fixed in the middle of the window has none after the fix."""
    if ticket["status"] != "Closed" or ticket["resolution"] != "Fixed" or not ticket["resolutiondate"]:
        return []
    branches = set()
    for version in ticket["fixversions"]:
        match = FIX_VERSION_REGEX.match(version)
        if match and VERSION_REGEX.match(match.group(1)):
            branches.add(match.group(1))
    if above_origin and branches:
        origin = min(branches, key=branch_order)
        branches |= {r["branch"] for r in release_rows if branch_order(r["branch"]) >= branch_order(origin)}
    resolved = parse_time(ticket["resolutiondate"])
    return [r for r in release_rows if r["branch"] in branches and (any_date or parse_time(r["dt"]) > resolved)]


def pull_module():
    """The pull script as a module. Its GitHub helpers (token, retries, quota) are the ones its not_merged_to_all_yet
    list is built with, so a fix is looked for the same way in both."""
    global PULL_MODULE
    if PULL_MODULE is None:
        spec = importlib.util.spec_from_file_location("build_mtr_test_failures_report", PULL_SCRIPT)
        module = importlib.util.module_from_spec(spec)
        sys.modules[spec.name] = module
        spec.loader.exec_module(module)
        PULL_MODULE = module
    return PULL_MODULE


def branch_order(branch: str) -> tuple[int, int, int]:
    """Release branches oldest first, and main, which everything is merged up into, last."""
    if branch == "main":
        return (1, 0, 0)
    major, minor = branch.split(".")
    return (0, int(major), int(minor))


def fix_scope(merged: list[str], missing: list[str]) -> str:
    """Where a fix is, to read after 'Fixed': 'only in 11.8 and below' when the branches that have it run on from the
    bottom, 'in all branches' when none lacks it. When they do not run on from the bottom (13.0 lacks what 12.3 and 13.1
    have), the shorter of the two lists: 'in all branches except 13.0, main' or 'only in 10.11, 11.8'."""
    if not merged:
        return "in no release branch"
    if not missing:
        return "in all branches"
    top = max(merged, key=branch_order)
    if not any(branch_order(branch) < branch_order(top) for branch in missing):
        return f"only in {top} and below"
    if len(missing) < len(merged):
        return "in all branches except " + ", ".join(sorted(missing, key=branch_order))
    return "only in " + ", ".join(sorted(merged, key=branch_order))


def fix_branches_state(ticket: dict, failing: set[str], quiet: bool = False) -> dict | None:
    """Which release branches have the fix of a Closed/Fixed ticket, from GitHub. Jira's Fix Version/s say where the fix is
    meant to go, not where it has got to: they are filled in for every branch when it is pushed. The fix commit is looked
    for as the pull script does for not_merged_to_all_yet, on the oldest Fix Version/s branch (a fix is pushed there and
    merged up), by the MDEV key in the commit subject, around the date the ticket was resolved. Then it is compared with
    the head of every Fix Version/s branch and of every branch the test fails on. Raises GitError when no commit is found.
    quiet returns None instead of raising GitError when there is no commit to follow (a fix that carries no MDEV key, a Galera
    library update say: nothing can be said about it)."""
    pull = pull_module()
    fix_branches = pull.fix_version_branches(ticket["fixversions"])
    if not fix_branches:
        if quiet:
            return None
        raise GitError(f"{ticket['key']} has no release branch among its Fix Version/s ({', '.join(ticket['fixversions']) or 'none'})")
    resolved = parse_time(ticket["resolutiondate"])
    since = pull.github_date(max(parse_time(ticket["created"]), resolved - timedelta(days=pull.FIX_COMMIT_LOOKBACK_DAYS)))
    until = pull.github_date(resolved + timedelta(days=pull.FIX_COMMIT_SLACK_DAYS))
    commit = pull.find_fix_commit(ticket["key"], fix_branches[0], since, until)
    if commit is None:
        if quiet:
            return None
        raise GitError(f"no commit naming {ticket['key']} on {fix_branches[0]} between {since} and {until}")
    merged: list[str] = []
    not_merged: list[str] = []
    for branch in sorted({*fix_branches, *failing}, key=branch_order):
        has_fix = pull.branch_contains(commit["sha"], branch)
        if has_fix is not None:  # None: no such branch
            (merged if has_fix else not_merged).append(branch)
    return {"fix_commit": commit, "merged_to": merged, "not_merged_to": not_merged}


def checked_git(call):
    """call() that never raises: (result, "") or (None, why). A spent GitHub quota is remembered, as every later
    request of the run would fail the same way."""
    global GIT_BLOCKED, GIT_FAILURES
    if GIT_BLOCKED:
        return None, GIT_BLOCKED
    try:
        return call(), ""
    except Exception as exc:  # GitHub down, out of quota or the pull script changed: the Jira result must survive that
        reason = (str(exc) if isinstance(exc, GitError) else f"{type(exc).__name__}: {exc}")[:300]
        if not isinstance(exc, GitError):
            # The pull script's requests retry for minutes: a GitHub that does not answer must not stall every test
            GIT_FAILURES += 1
            if getattr(exc, "rate_limited", False) or GIT_FAILURES >= GIT_MAX_FAILURES:
                GIT_BLOCKED = reason
        return None, reason


def checked_fix_state(ticket: dict, failing: set[str]) -> tuple[dict | None, str]:
    """fix_branches_state() that never raises: (state, "") or (None, why)."""
    return checked_git(lambda: fix_branches_state(ticket, failing))


def split_by_fix(fix_sha: str, rows: list[dict]) -> tuple[list[dict], list[dict], list[dict]]:
    """The failing runs told apart by what their build had: (with the fix, without it, unknown). A build has the fix when its
    commit contains the fix commit. GitHub compares the two: 'ahead' (the build went on from the fix) and 'identical' say yes,
    'diverged' (the build went its own way, as a branch does that has not had the merge-up yet) and 'behind' say no. That is
    the pull script's branch_contains(), which keeps its answers: a commit that ten tests failed on costs one request. As
    there, the fix is taken to travel by merge-up from the oldest Fix Version/s branch; a fix applied to each branch by its own
    commit would read as missing. Unknown: GitHub has no such commit, or the run has none."""
    pull = pull_module()
    commits = sorted({r["commit"] for r in rows if r.get("commit")})
    if len(commits) > GIT_MAX_COMMIT_CHECKS:
        raise GitError(f"{len(commits)} different failing commits (more than {GIT_MAX_COMMIT_CHECKS}) were not compared with the fix commit")
    has_fix = {commit: pull.branch_contains(fix_sha, commit) for commit in commits}
    return ([r for r in rows if has_fix.get(r.get("commit")) is True],
            [r for r in rows if has_fix.get(r.get("commit")) is False],
            [r for r in rows if has_fix.get(r.get("commit")) is None])


def rows_with_fix(record: dict, rows: list[dict]) -> list[dict]:
    """The failing runs on builds that have the fix of a not_merged_to_all_yet record. A branch never loses a commit: from its first
    build with the fix on they all have it. So GitHub is asked for that build only (is it the oldest failing one, else a binary search),
    not for every build: two tests that fail all week on three branches would use up half of the 60 anonymous requests an hour. The
    builds are put in the order they first failed in; one that overtook another around the merge-up can put a count off by one."""
    contains = pull_module().branch_contains
    sha = record["fix_commit"]["sha"]
    found: list[dict] = []
    for branch in record["merged_to"]:
        runs = sorted((r for r in rows if r["branch"] == branch and r.get("commit")), key=lambda r: r["dt"])
        commits = list(dict.fromkeys(r["commit"] for r in runs))
        if commits:
            first = 0 if contains(sha, commits[0]) else bisect_left(commits, True, lo=1, key=lambda commit: bool(contains(sha, commit)))
            with_fix = set(commits[first:])
            found += [r for r in runs if r["commit"] in with_fix]
    return found


def compare_builds_with_fix(result: dict, release: list[dict], any_date: bool = False) -> None:
    """Sorts the failures that the dates call 'after the fix' by what the failing build had (result["git"] is known). Only a
    build that contains the fix commit is still failing after the fix (after_fix). A failure on a build without it ran before
    the fix reached the branch: when the head of the branch has the fix now it is history (before_fix, with the date of the last
    one), when the head lacks it too the merge-up is still to come (waiting_fix). When GitHub cannot say (git_error is set), or
    cannot compare some run, that failure stays in after_fix, as the dates read it, and fix_checked is False: the report says
    that it is not (all) checked rather than drop a failure. any_date sorts the failures dated before the ticket was resolved too."""
    git = result["git"]
    rows = after_fix_rows(result["fixed"], release, above_origin=True, any_date=any_date)
    # A build on a branch whose head lacks the fix lacks it too (its commit is in the history of the head), so it costs no request
    waiting_rows = [r for r in rows if r["branch"] in git["not_merged_to"]]
    to_check = [r for r in rows if r["branch"] not in git["not_merged_to"]]
    split, why = checked_git(lambda: split_by_fix(git["fix_commit"]["sha"], to_check))
    if split is None:
        result["git_error"] = why
        return
    with_fix, without_fix, unknown = split
    without_fix = without_fix + waiting_rows
    head_has_fix = set(git["merged_to"])
    result["fix_checked"] = not unknown
    result["after_fix"] = Counter(r["branch"] for r in with_fix + unknown)
    result["before_fix"] = Counter(r["branch"] for r in without_fix if r["branch"] in head_has_fix)
    result["waiting_fix"] = Counter(r["branch"] for r in without_fix if r["branch"] not in head_has_fix)
    for row in sorted(without_fix, key=lambda r: r["dt"]):
        if row["branch"] in head_has_fix:
            result["before_fix_last"][row["branch"]] = row["dt"][:10]


def words(text: str) -> str:
    """Only the lower-case words, so a failure line that a ticket quotes with escaped quotes or JSON \\n still matches."""
    return " " + re.sub(r"[^a-z0-9]+", " ", re.sub(r"\\[nrt]", " ", text.lower())).strip() + " "


def names_test(summary: str, name: str) -> bool:
    """Does the title name this very test (suite.test or the bare test name)? A longer test that starts with the name is another
    test: galera_wan is not galera_wan_restart_sst, and MDEV-41012 is not MDEV-41012-collision."""
    return re.search(rf"(?<!\w){re.escape(name)}(?!-?\w)", summary, re.IGNORECASE) is not None


def names_longer_test(summary: str, name: str) -> bool:
    """Does the title name a longer test that starts with this name?"""
    return re.search(rf"(?<!\w){re.escape(name)}-?\w", summary, re.IGNORECASE) is not None


def same_failure(ticket: dict, sig: str) -> bool | None:
    """Is the failure line in the ticket (title, description or a comment)? None when there is no line to compare. A changed
    line of a result diff ('-) ENGINE=Aria DEFAULT CHARSET=latin1 ...') is compared without its +/- sign, when it has three
    words or more: a ticket that holds it is about the failure (True), but one that does not may still quote the diff in other
    words, so for a diff line the answer is True or None, never False (a title match is not dropped for it)."""
    diff = sig.startswith(("+", "-"))
    line = sig[1:] if diff else sig
    if not line.strip() or not words(line).strip() or (diff and len(words(line).split()) < 3):
        return None
    fields = jira_issue(ticket["key"], "summary,description,comment").get("fields") or {}
    time.sleep(JIRA_SLEEP_SECONDS)
    comments = " ".join(c.get("body") or "" for c in (fields.get("comment") or {}).get("comments") or [])
    found = words(line) in words(" ".join([fields.get("summary") or "", fields.get("description") or "", comments]))
    return True if found else (None if diff else False)


def key_number(key: str) -> int:
    """The number of a ticket key (MDEV-41995 gives 41995), 0 for a key without one."""
    match = re.search(r"\d+$", key)
    return int(match.group()) if match else 0


def linked_follow_ups(own: dict, seen: set[str], sig: str) -> list[dict]:
    """The Closed tickets that the test's own ticket relates to (Jira type Relates, either direction) and that the search did
    not find, whose text holds the failure line. A failure of a test after its own ticket was fixed is often a follow-up (a result
    file that went stale in a merge-up, say) filed as an MDEV of its own and linked to the ticket that added the test, not always
    with the test name in its title, and its fix is not the fix of the test's own ticket. Jira gives the status of a linked
    ticket in the link, so an open one costs no request; at most LINKED_MAX closed ones are read, the newest first (a follow-up
    is filed after the ticket it follows, so it has the higher number). A ticket whose text lacks the failure line, or that has
    no line to compare, says nothing about this failure and is left out. seen: the keys already found."""
    keys: list[str] = []
    for link in own["links"]:
        if link["type"] == "Relates" and link["status"] == "Closed" and link["key"] and link["key"] not in seen and link["key"] not in keys:
            keys.append(link["key"])
    keys.sort(key=key_number, reverse=True)
    found: list[dict] = []
    for key in keys[:LINKED_MAX]:
        ticket = follow_duplicates(issue_row(jira_issue(key)))
        time.sleep(JIRA_SLEEP_SECONDS)
        if ticket["key"] in seen or ticket["key"] in {t["key"] for t in found}:
            continue
        ticket["via"] = f"linked to {own['key']}"
        ticket["same_failure"] = same_failure(ticket, sig)
        if ticket["same_failure"] is True:
            found.append(ticket)
    return found


def fix_reference(tickets: list[dict]) -> dict | None:
    """The Closed/Fixed ticket whose fix the failures of a test named after its own MDEV are measured against. Of the tickets
    whose text holds the failure line (the test's own ticket, a follow-up found by the test name, one linked to the own ticket)
    the one resolved last: a follow-up is filed because an earlier fix was not enough, so a failure is a failure after the fix
    only when its build has the latest fix. When no ticket's text holds the line, the test's own ticket, whatever its text says,
    as before. None when there is no such fixed ticket."""
    fixed = [t for t in tickets if t["status"] == "Closed" and t["resolution"] == "Fixed" and t["resolutiondate"]]
    about = [t for t in fixed if t["same_failure"] is True]
    if about:
        return max(about, key=lambda t: parse_time(t["resolutiondate"]))
    return next((t for t in fixed if t["via"] == "key in the test name"), None)


def platform_tickets(platform: str) -> tuple[int, list[dict]]:
    """How many tickets mention the platform (exact phrase), and those of them that are Closed/Fixed, a duplicate as the
    ticket it duplicates. A phrase that more than PLATFORM_MAX_HITS tickets carry gives no tickets."""
    if platform not in PLATFORM_TICKETS:
        jql = 'project = MDEV AND text ~ "\\"%s\\"" ORDER BY created DESC' % platform
        data = jira_json("/rest/api/2/search/jql", {"jql": jql, "fields": JIRA_FIELDS, "maxResults": PLATFORM_MAX_HITS})
        time.sleep(JIRA_SLEEP_SECONDS)
        tickets: list[dict] = []
        total = len(data.get("issues", []))
        if not data.get("isLast"):
            # A search gives no total; Jira counts the hits on request
            total = jira_json("/rest/api/2/search/approximate-count", body={"jql": jql})["count"]
            time.sleep(JIRA_SLEEP_SECONDS)
        if total <= PLATFORM_MAX_HITS:
            for issue in data.get("issues", []):
                ticket = follow_duplicates(issue_row(issue))
                if ticket["status"] == "Closed" and ticket["resolution"] == "Fixed" and ticket["key"] not in {t["key"] for t in tickets}:
                    tickets.append(ticket)
        PLATFORM_TICKETS[platform] = (total, tickets)
    return PLATFORM_TICKETS[platform]


def lookup_jira(info: dict, rows_by_test: dict[str, list[dict]]) -> dict:
    test = info["test"]
    # after_fix: failures on builds that have the fix; waiting_fix: on builds without it, on a branch that still lacks it; before_fix
    # (and before_fix_last, the date of the last one per branch): on builds without it, on a branch that has it now. Until
    # GitHub has compared the builds with the fix (fix_checked) after_fix only holds the failures dated after the ticket was resolved.
    # related: open or closed tickets of other tests with the same failure line in their title, a hint and never the link
    result = {"failed": False, "errors": [], "queries": [], "tickets": [], "mentioned": [], "related": [], "own": None, "fixed": None, "fix_status": "",
              "git": None, "git_error": "", "after_fix": Counter(), "waiting_fix": Counter(), "before_fix": Counter(),
              "before_fix_last": {}, "fix_checked": False, "pr": None, "pr_error": "", "git_key": ""}
    release = [r for r in rows_by_test.get(test, []) if VERSION_REGEX.match(r["branch"])]
    # A fix that the pull script lists as not merged everywhere explains the failures on builds without it, and no others. When a failing
    # build has it, the test goes through the checks below as if there were no such fix, with the failure text of those builds. When GitHub
    # cannot say, the fix stays the explanation and a note tells that the builds were not compared with it
    if info["not_merged"]:
        pending_fix = info["not_merged"]
        result["git_key"] = nm_mdev(pending_fix)["key"]
        past, result["git_error"] = checked_git(lambda: rows_with_fix(pending_fix, release))
        if past:
            with_fix = Counter(r["branch"] for r in past)
            text = dominant_text(past) or info["text"]
            info.update(not_merged=None, text=text, excerpt=excerpt(text),
                        past_fix={"key": result["git_key"], "with": with_fix, "without": info["per_branch"] - with_fix})
    past_key = info["past_fix"]["key"] if info["past_fix"] else ""
    bare = test.split(".", 1)[-1]
    terms = [("test name", test)]
    if "." in test:
        terms.append(("bare test name", bare))
    frag = fragment(info["text"])
    if frag:
        terms.append(("failure text", frag))
    sig = changed_or_content_lines(info["text"])[0] if info["text"] else ""
    seen: set[str] = set()
    # Tickets that a search found by their text, while their title lacks the term of that search: the next term may be in the title
    # ('Galera test failure on galera_toi_definer_check' holds the bare test name, not galera.galera_toi_definer_check, and the
    # search for the whole name finds it first by the CURRENT_TEST line in its description)
    title_demoted: set[str] = set()
    try:
        for how, term in terms:
            if not re.fullmatch(r"[\w .+:'()-]+", term):
                continue
            rows = jira_search(term)
            result["queries"].append((how, term, len(rows)))
            time.sleep(JIRA_SLEEP_SECONDS)
            if how == "failure text":
                # A test gets a ticket of its own, also when another test fails with the same line
                result["related"] = [r for r in rows if r["key"] not in seen and term.lower() in r["summary"].lower()]
                break
            found = False
            for row in rows:
                if row["key"] in seen and row["key"] not in title_demoted:
                    continue
                if not names_test(row["summary"], term):
                    if row["key"] not in seen:
                        seen.add(row["key"])
                        title_demoted.add(row["key"])
                        # The ticket of a longer test that starts with this name does not even mention this one
                        if not names_longer_test(row["summary"], bare):
                            row["via"] = how
                            result["mentioned"].append(row)
                    continue
                if row["key"] in title_demoted:
                    # Its title names the test after all: it is no longer only mentioned
                    title_demoted.discard(row["key"])
                    result["mentioned"] = [m for m in result["mentioned"] if m["key"] != row["key"]]
                seen.add(row["key"])
                row["via"] = how
                ticket = follow_duplicates(row)
                ticket["same_failure"] = same_failure(ticket, sig)
                # A title that names the test is not enough: a ticket whose text lacks this failure line is about another failure
                if ticket["same_failure"] is False:
                    result["mentioned"].append(ticket)
                else:
                    result["tickets"].append(ticket)
                    found = found or ticket["key"] != past_key
            if found:
                break
        # A test named after a ticket (galera.MDEV-40727) is not found by the phrase search: fetch the key. It is the
        # test's own ticket whatever its text says, so it is never listed as only mentioned
        key = KEY_IN_NAME_REGEX.search(test)
        if key:
            own = issue_row(jira_issue(f"MDEV-{key.group(1)}"))
            time.sleep(JIRA_SLEEP_SECONDS)
            own["via"] = "key in the test name"
            if own["status"] == "Closed":
                own["same_failure"] = same_failure(own, sig)
            result["own"] = own
            # A follow-up of the test (filed after the own ticket was fixed, linked to it) has a fix of its own: the failures are
            # measured against the fix of the ticket whose text holds this failure line, the latest one (fix_reference), and
            # against the own ticket's fix only when no ticket does
            follow_ups = linked_follow_ups(own, seen | {own["key"]}, sig) if own["status"] == "Closed" else []
            result["tickets"] = [own] + [t for t in result["tickets"] if t["key"] != own["key"]] + follow_ups
            result["mentioned"] = [t for t in result["mentioned"] if t["key"] != own["key"]]
            reference = fix_reference(result["tickets"])
            result["after_fix"] = Counter(r["branch"] for r in after_fix_rows(reference, release)) if reference else Counter()
            if result["after_fix"]:
                result["fixed"] = reference
        # Any test: a recent Closed/Fixed ticket whose text holds the failure line (the test's own, or one whose title names the test, as
        # 'Galera test failure on galera_toi_definer_check' does) explains the failures when its fix has still to be merged up to a branch
        # the test fails on, or when every failing build lacks the fix that its branch has now. When a failing build has the fix, or GitHub
        # cannot compare one, the ticket explains nothing: it is dropped and the test needs a bug. No 'still failing after the fix' for
        # it, as its text may be about another failure of the test. Not when the above has a fix for the test already, or has ruled this one out.
        reference = fix_reference(result["tickets"])
        if (reference and reference["key"] != past_key and not result["fixed"] and not info["not_merged"]
                and all(t["status"] == "Closed" for t in result["tickets"]) and fix_is_recent(reference, info)):
            result["git_key"] = reference["key"]
            result["git"], result["git_error"] = checked_git(lambda: fix_branches_state(reference, set(info["per_branch"]), quiet=True))
            if result["git"]:
                result["fixed"] = reference
                compare_builds_with_fix(result, release, any_date=True)
                pending = set(still_to_reach(fix_record(info, result))) & set(info["per_branch"])
                if result["after_fix"] or not (pending or sum(result["before_fix"].values()) == len(release)):
                    result.update(git=None, fixed=None, after_fix=Counter(), waiting_fix=Counter(), before_fix=Counter(),
                                  before_fix_last={}, fix_checked=False)
        # Failures that follow the platform (here all of them on Fedora 45 and Ubuntu 26.10 builders) are often one environment
        # change whose ticket never names the test or the failure line: look for a ticket that mentions the platform, was fixed
        # shortly before the failures began and has failures on its fix branches dated after it was fixed (whether those builds
        # had the fix is settled below). Not when an open ticket, the test's own ticket or a fix that is not merged everywhere
        # already explains the test.
        if info["platforms"] and not info["not_merged"] and not result["fixed"] and all(t["status"] == "Closed" for t in result["tickets"]):
            since = (info["onset"] - timedelta(days=PLATFORM_FIX_DAYS)).date().isoformat()
            for platform in info["platforms"]:
                mentions, fixed_tickets = platform_tickets(platform)
                result["queries"].append(("builder OS", platform, mentions))
                for ticket in fixed_tickets:
                    after = Counter(r["branch"] for r in after_fix_rows(ticket, release)) if ticket["resolutiondate"][:10] >= since else Counter()
                    if after and ticket["key"] not in {past_key, *(t["key"] for t in result["tickets"])}:
                        ticket = dict(ticket, via=f"builder OS '{platform}'")
                        result["tickets"].append(ticket)
                        if not result["fixed"]:
                            result["fixed"], result["after_fix"] = ticket, after
        # Which release branches have the fix of that ticket, and which of the failing builds had it. Not for a fix the pull
        # script found (its record says already), and not when an open ticket wins, as the test is then not listed as fixed.
        if result["fixed"] and not result["git"] and not info["not_merged"] and all(t["status"] == "Closed" for t in result["tickets"]):
            result["git_key"] = result["fixed"]["key"]
            result["git"], result["git_error"] = checked_fix_state(result["fixed"], set(info["per_branch"]))
            if result["git"]:
                compare_builds_with_fix(result, release)
        # The Jira state of the fix that the pull script found but that is not merged everywhere yet (the slide summary names it)
        fix_key = nm_mdev(info["not_merged"])["key"] if info["not_merged"] else ""
        if fix_key:
            result["fix_status"] = issue_row(jira_issue(fix_key))["status"]
            time.sleep(JIRA_SLEEP_SECONDS)
        # A fix that has still to be merged up to a branch the test fails on is named with its pull request (GitHub says which one
        # brought the fix commit in), not with the commit alone: the report says "Fix (PR #6251, closed MDEV-42493) not merged up
        # fully to 11.8, 12.3, 13.2, main". The pull script's record and the git check above both give the commit
        record = fix_record(info, result)
        if record and set(still_to_reach(record)) & set(info["per_branch"]) and (record["commit"] or {}).get("sha"):
            commit = record["commit"]
            result["pr"], result["pr_error"] = checked_git(lambda: fix_pull_request(commit["sha"], commit.get("branch", "")))
        # The namesakes about another failure come first among the tickets that are only mentioned
        result["mentioned"].sort(key=lambda t: t["same_failure"] is not False)
    except JiraError as exc:
        result["failed"] = True
        result["errors"].append(str(exc))
    except Exception as exc:  # a surprise in one lookup must not cost the report
        result["failed"] = True
        result["errors"].append(f"{type(exc).__name__}: {exc}")
    return result


# fix commit -> the merged pull request that brought it in ({number, url}; None: it came with none), one GitHub request per commit and run
PULL_REQUESTS: dict[str, dict | None] = {}


def fix_pull_request(sha: str, branch: str = "") -> dict | None:
    """The merged pull request that brought a fix commit in, from GitHub: {number, url}, None when the commit came with none (pushed on
    its own). A fix is merged up as the same commit, so it is the pull request of the branch the fix was pushed to that counts: that
    one first. Raises what the pull script's GitHub helper raises (quota, network); checked_git() catches that."""
    if sha not in PULL_REQUESTS:
        pulls = pull_module().github_json(f"commits/{sha}/pulls", {"per_page": 10}, list)
        merged = sorted((p for p in pulls if p.get("merged_at")),
                        key=lambda p: ((p.get("base") or {}).get("ref") != branch, p["merged_at"]))
        PULL_REQUESTS[sha] = {"number": merged[0]["number"], "url": merged[0]["html_url"]} if merged else None
    return PULL_REQUESTS[sha]


def fix_is_recent(ticket: dict, info: dict) -> bool:
    """Was the ticket resolved no more than UNMERGED_FIX_DAYS before the first failure of the window (or after it)? An older fix has
    long been merged up, so its merge state is not worth the GitHub requests."""
    return bool(info["onset"]) and parse_time(ticket["resolutiondate"]) >= info["onset"] - timedelta(days=UNMERGED_FIX_DAYS)


def fix_record(info: dict, jira: dict) -> dict | None:
    """The fix behind a test and where it has got to: the pull script's not_merged_to_all_yet record, else the git check of the
    Closed/Fixed ticket. {key, status, commit, merged_to, not_merged_to, pr}; None when there is no fix commit to speak of."""
    if info["not_merged"]:
        nm = info["not_merged"]
        commit = nm.get("fix_commit")
        return {"key": nm_mdev(nm)["key"], "status": jira["fix_status"], "commit": commit if isinstance(commit, dict) else {},
                "merged_to": nm.get("merged_to") or [], "not_merged_to": nm.get("not_merged_to") or [], "pr": jira["pr"]}
    if jira["git"] and jira["fixed"]:
        git = jira["git"]
        return {"key": jira["fixed"]["key"], "status": jira["fixed"]["status"], "commit": git["fix_commit"],
                "merged_to": git["merged_to"], "not_merged_to": git["not_merged_to"], "pr": jira["pr"]}
    return None


def still_to_reach(record: dict) -> list[str]:
    """The branches that have not got the fix yet, oldest first and main last. Only those above the branch the fix was pushed to: a fix
    is merged up and never down, so a branch below it is not waiting for anything."""
    origin = (record["commit"] or {}).get("branch") or ""
    missing = record["not_merged_to"]
    if VERSION_REGEX.match(origin):
        missing = [b for b in missing if branch_order(b) > branch_order(origin)]
    return sorted(missing, key=branch_order)


def unmerged_failing(info: dict) -> list[str]:
    """The branches the test fails on that the fix of its ticket has still to reach (none: nothing is waiting, or no fix commit is known)."""
    record = fix_record(info, info["jira"])
    return [b for b in still_to_reach(record) if b in info["per_branch"]] if record else []


def fix_refs(record: dict, markdown: bool) -> str:
    """The fix named by its pull request and its ticket: 'PR #6251, closed MDEV-42493' (links in the report). The commit stands in for
    the pull request when GitHub knows none."""
    pr, commit = record["pr"], record["commit"] or {}
    what = ""
    if pr:
        what = f"[PR #{pr['number']}]({pr['url']})" if markdown else f"PR #{pr['number']}"
    elif commit.get("sha"):
        short = commit["sha"][:12]
        what = f"commit [{short}]({commit['url']})" if markdown and commit.get("url") else f"commit {short}"
    key = (ticket_link(record["key"]) if markdown else record["key"]) if record["key"] else ""
    return ", ".join(filter(None, [what, f"{(record['status'] or '').lower()} {key}".strip()]))


def not_merged_up_text(info: dict, markdown: bool) -> str:
    """'Fix (PR #6251, closed MDEV-42493) not merged up fully to 11.8, 12.3, 13.2, main': the fix of the test's ticket has still to be
    merged up to a branch the test fails on. A build that has the fix and still fails is added to it. '' when that is not the case."""
    if not unmerged_failing(info):
        return ""
    jira = info["jira"]
    record = fix_record(info, jira)
    text = f"Fix ({fix_refs(record, markdown)}) not merged up fully to {', '.join(still_to_reach(record))}"
    if jira["after_fix"] and not info["not_merged"]:
        if markdown:
            text += ("; still failing after the fix on " + ", ".join(sorted(jira["after_fix"], key=branch_order))
                     + ("" if jira["fix_checked"] else f" ({UNCHECKED})"))
        elif jira["fix_checked"]:
            text += ", still failing on a build that has it"
    return text


def past_fix_text(info: dict, markdown: bool) -> str:
    """'fails on builds that have the MDEV-42921 fix: 10.11 (19), 11.4 (3)': the failures that a fix does not explain although it is not
    merged everywhere yet; the report adds those on builds without it. '' when there is no such fix."""
    past = info["past_fix"]
    if not past:
        return ""
    text = f"fails on builds that have the {ticket_link(past['key']) if markdown else past['key']} fix: {counts_text(past['with'])}"
    return text + (f", and on builds without it: {counts_text(past['without'])}" if markdown and past["without"] else "")


def category(info: dict) -> str:
    jira = info["jira"]
    if info["not_merged"]:
        return "fixed_but_failing"
    # An open ticket about the test wins over a closed namesake: galera.mdev-22063 fails for an
    # unrelated reason, MDEV-22063 itself was fixed long ago
    if any(t["status"] != "Closed" for t in jira["tickets"]):
        return "open"
    # A fix that has not been merged up to a branch the test fails on yet explains the failures, whatever their dates
    if jira["after_fix"] or jira["waiting_fix"] or unmerged_failing(info):
        return "fixed_but_failing"
    # Every failure ran on a build without the fix, and the branch has it now: the ticket explains them, nothing is left to do
    if jira["before_fix"]:
        return "fixed_since"
    # A closed ticket is a link only through its fix (above): on its own it does not say why the test fails now
    return "lookup_failed" if jira["failed"] else "needs_bug"


# ---------------------------------------------------------------------------------------------
# Report content
# ---------------------------------------------------------------------------------------------
def ticket_link(key: str) -> str:
    return f"[{key}]({JIRA_URL}/browse/{key})"


def ticket_text(ticket: dict) -> str:
    status = ticket["status"] + (f"/{ticket['resolution']}" if ticket["resolution"] else "")
    text = f"{ticket_link(ticket['key'])} {status}"
    if ticket["dup_of"]:
        text += f" (original of {ticket['dup_of']})"
    if ticket["via"] == "key in the test name":
        text += " (the test's own ticket)"
    elif ticket["via"].startswith("linked to"):
        text += f" ({ticket['via']}, its text holds the failure line)"
    elif ticket["via"].startswith("builder OS"):
        text += f" (found by {ticket['via']}: the ticket does not name this test, confirm by hand)"
    return text


def mention_text(ticket: dict) -> str:
    """A ticket that only mentions the test: how it ended and when, so an old closed namesake reads as one."""
    ended = ticket["resolution"] or ticket["status"]
    return f"{ticket_link(ticket['key'])} ({ended}{' ' + ticket['resolutiondate'][:4] if ticket['resolutiondate'] else ''})"


def nm_mdev(record: dict) -> dict:
    """The MDEV of a not_merged_to_all_yet record as {key, url, summary}; it is an object there, but accept a plain key too."""
    mdev = record.get("mdev") or {}
    if isinstance(mdev, str):
        return {"key": mdev, "url": f"{JIRA_URL}/browse/{mdev}", "summary": ""}
    return {"key": mdev.get("key", ""), "url": mdev.get("url", ""), "summary": mdev.get("summary", "")}


def nm_fix_commit_text(record: dict) -> str:
    fix = record.get("fix_commit")
    if isinstance(fix, dict) and fix.get("sha"):
        return f"[{fix['sha'][:12]}]({fix.get('url', '')}) on {fix.get('branch', '?')} ({(fix.get('date') or '')[:10]})"
    return str(fix or "unknown")


def counts_text(counts: Counter) -> str:
    """'12.3 (24), 13.1 (24)': failures per branch, the oldest branch first and main last."""
    return ", ".join(f"{branch} ({counts[branch]})" for branch in sorted(counts, key=branch_order))


def before_fix_text(jira: dict) -> str:
    """'12.3 (24, last 2026-10-30), main (24, last 2026-10-31)': the failures on builds that did not have the fix yet."""
    return ", ".join(f"{branch} ({jira['before_fix'][branch]}, last {jira['before_fix_last'][branch]})"
                     for branch in sorted(jira["before_fix"], key=branch_order))


def status_text(info: dict) -> str:
    jira = info["jira"]
    past = past_fix_text(info, True)
    if category(info) in ("needs_bug", "lookup_failed"):
        # No link: closed tickets of the test are not named as one, tickets that only mention it and those of other tests are hints
        mentioned = ", ".join(mention_text(t) for t in jira["mentioned"][:3])
        text = "Jira lookup failed" if jira["failed"] else f"only mentioned in {mentioned}" if mentioned else "No MDEV"
        related = [f"{ticket_link(t['key'])} {t['status']}" for t in jira["related"] if t["status"] != "Closed"][:3]
        return (text + (f"; {past}" if past else "")
                + ("; tickets of other tests with the same failure text: " + ", ".join(related) if related else ""))
    parts = []
    fixed_key = nm_mdev(info["not_merged"])["key"] if info["not_merged"] else ""
    # '' unless the fix has still to be merged up to a branch the test fails on; it then names the pull request, the ticket, the
    # branches and any build that has the fix and still fails, so the lines below would only say the same again
    unmerged = not_merged_up_text(info, True)
    if info["not_merged"]:
        parts.append(unmerged or (f"{ticket_link(fixed_key)} fixed, not merged everywhere" if fixed_key else "fix not merged everywhere"))
    parts += [ticket_text(t) for t in jira["tickets"] if t["key"] != fixed_key][:3]
    if jira["git"]:
        parts.append(unmerged or "fixed " + fix_scope(jira["git"]["merged_to"], jira["git"]["not_merged_to"]))
    if not info["not_merged"]:
        if jira["after_fix"] and not unmerged:
            parts.append("still failing after the fix on " + ", ".join(sorted(jira["after_fix"], key=branch_order))
                         + ("" if jira["fix_checked"] else f" ({UNCHECKED})"))
        if jira["waiting_fix"] and not unmerged:
            parts.append("failing on " + ", ".join(sorted(jira["waiting_fix"], key=branch_order)) + ", which do not have the fix yet")
        if jira["before_fix"]:
            parts.append("failed before the fix reached the branch: " + before_fix_text(jira))
    if past:
        parts.append(past)
    # Shown, not dropped: the failure line may be in the ticket in other words
    namesakes = [t for t in jira["mentioned"] if t["same_failure"] is False and t["key"] != fixed_key][:2]
    if namesakes:
        parts.append("also names the test, but its text lacks this failure line: " + ", ".join(mention_text(t) for t in namesakes))
    return "; ".join(parts)


def branches_text(info: dict, with_commit: bool = False) -> str:
    if with_commit:
        return ", ".join(f"{b}: {info['per_branch'][b]} (last {info['last'][b][0][:12]} at {info['last'][b][1]})"
                         for b, _ in info["per_branch"].most_common())
    return ", ".join(f"{b}: {c}" for b, c in info["per_branch"].most_common())


def slide_jira(info: dict) -> str:
    """The Jira line of the single-slide summary: the section the test falls in, then its ticket."""
    jira, kind = info["jira"], category(info)
    if kind == "needs_bug":
        past = past_fix_text(info, False)
        return f"Needs a bug, {past}" if past else "Needs a bug (no MDEV found)"
    if kind == "lookup_failed":
        return "Jira lookup failed"
    if kind == "open":
        return "Known, open " + ", ".join([t["key"] for t in jira["tickets"] if t["status"] != "Closed"][:3])
    if kind == "fixed_but_failing":
        # The fix has still to be merged up to a branch the test fails on: the fix by its PR and ticket, and the branches that wait for it
        unmerged = not_merged_up_text(info, False)
        if unmerged:
            return unmerged
        # Where the fix is: the pull script's record says for a fix it found, GitHub for the others (None: could not ask)
        if info["not_merged"]:
            nm = info["not_merged"]
            ticket = " ".join(filter(None, [jira["fix_status"].lower(), nm_mdev(nm)["key"]]))
            if not nm.get("merged_to"):
                return "not_merged_to_all_yet" + (f", {ticket}" if ticket else "")
            return f"Fixed {fix_scope(nm['merged_to'], nm.get('not_merged_to') or [])}. {ticket}"
        fixed = jira["fixed"]
        ticket = f"closed {fixed['key']}"
        if not jira["git"]:
            return f"Fixed in Jira but still failing, {ticket}"
        where = fix_scope(jira["git"]["merged_to"], jira["git"]["not_merged_to"])
        # Compared with the failing builds: still failing means a build that has the fix failed. Not compared: the old reading
        # (every branch has the fix and fails anyway; with a branch still waiting for it, its failures are the merge-up's)
        still = bool(jira["after_fix"]) if jira["fix_checked"] else where == "in all branches"
        return f"Fixed {where}{', still failing' if still else ''}. {ticket}"
    # fixed_since
    where = fix_scope(jira["git"]["merged_to"], jira["git"]["not_merged_to"])
    return f"Fixed {where}, the failures predate the fix (last {max(jira['before_fix_last'].values())}). closed {jira['fixed']['key']}"


def slide_text(infos: list[dict]) -> str:
    """The single-slide summary: the top SLIDE_TESTS ranked tests as plain lines to paste onto a slide."""
    lines = []
    for number, info in enumerate(infos[:SLIDE_TESTS], 1):
        lines += [f"{number}.",
                  f"{info['test']}: {info['failures']}",
                  "Affected branches: " + "|".join(branch for branch, _ in info["per_branch"].most_common()),
                  "Fail text: " + info["excerpt"],
                  "Jira: " + slide_jira(info)]
    return "\n".join(lines)


def build_blocks(ctx: dict) -> tuple[list, dict]:
    infos = ctx["infos"]
    from_date, until_date = ctx["from_date"], ctx["until_date"]
    cats: dict[str, list[dict]] = {}
    for info in infos:
        cats.setdefault(category(info), []).append(info)
    needs = [i["test"] for i in cats.get("needs_bug", [])]
    headline = [
        f"{len(infos)} ranked tests, {sum(i['failures'] for i in infos)} failures on release branches; "
        f"{len(needs)} without an MDEV, {len(cats.get('fixed_but_failing', []))} fixed in Jira but still failing, "
        f"{len(cats.get('fixed_since', []))} fixed in Jira and failed only before the fix reached the branch, "
        f"{len(cats.get('open', []))} with an open MDEV"
        + (f", {len(cats.get('lookup_failed', []))} Jira lookups failed" if cats.get("lookup_failed") else "") + ".",
    ]
    if infos:
        top = infos[0]
        headline.append(f"Most failing: {top['test']} ({top['failures']} failures; {branches_text(top)}).")
    if needs:
        headline.append("Without an MDEV: " + ", ".join(needs[:5]) + (f" (+{len(needs) - 5} more)" if len(needs) > 5 else "") + ".")

    blocks: list = [
        ("title", f"Weekly MTR failure report ({LABEL}): {', '.join(SUITE_GROUPS)}"),
        ("p", f"Window {until_date} to {from_date} (UTC), generated {datetime.now(timezone.utc):%Y-%m-%d %H:%M}Z on {socket.gethostname()}. "
              "Release branches only (10.x to 13.x and main); PR and bb-* branches are not ranked."),
        ("p", f"Saved on {socket.gethostname()} in `{ctx['run_dir']}/`: report.md, report.html (this report) and rows_*.json.gz (every failing run of the window)."),
    ]
    if infos:
        blocks += [("h2", "Single-slide summary"), ("pre", slide_text(infos))]
    blocks += [
        ("h2", "Summary"),
        ("ul", [
            f"Suite groups: {', '.join(SUITE_GROUPS)}",
            f"Rows fetched: {ctx['rows_all']} on all branches, {ctx['rows_release']} on release branches",
            f"Distinct failing tests: {ctx['tests_all']} on all branches, {ctx['tests_release']} on release branches",
        ] + headline),
    ]
    if infos:
        blocks += [("h2", "Top failing tests"), ("table",
            ["Rank", "Test", "Failures", "Branches", "Builders (top 3)", "Failure excerpt", "MDEV status"],
            [[str(n), f"`{i['test']}`", str(i["failures"]), branches_text(i), i["top_builders"], f"`{i['excerpt']}`" if i["excerpt"] else "", status_text(i)]
             for n, i in enumerate(infos, 1)])]
    for info in cats.get("needs_bug", []):
        if info is cats["needs_bug"][0]:
            blocks.append(("h2", "Needs a bug (no MDEV found)"))
        blocks += [("h3", f"`{info['test']}`"), ("ul", [
            f"Branches (last commit): {branches_text(info, True)}",
            f"Builders: {info['top_builders']}",
            f"Verdict: {info['verdict']}",
            "Jira: " + status_text(info) + " (searched: " + "; ".join(f"{how} '{term}' = {n}" for how, term, n in info["jira"]["queries"]) + ")",
        ]), ("pre", "\n".join(info["text"].splitlines()[:8]))]
    if cats.get("lookup_failed"):
        blocks.append(("h2", "Jira lookup failed (not known whether these have an MDEV)"))
        blocks.append(("ul", [f"`{i['test']}`: {'; '.join(i['jira']['errors'])}" for i in cats["lookup_failed"]]))
    if cats.get("fixed_but_failing"):
        rows = []
        for info in cats["fixed_but_failing"]:
            record = fix_record(info, info["jira"])
            if info["not_merged"]:
                nm = info["not_merged"]
                fixed = nm_mdev(nm)
                detail = (f"fix commit {nm_fix_commit_text(nm)}; merged to {', '.join(nm.get('merged_to') or []) or '-'}; "
                          f"not merged to {', '.join(nm.get('not_merged_to') or []) or '-'}")
                mdev = ticket_link(fixed["key"]) if fixed["key"] else "-"
                summary = fixed["summary"]
            else:
                jira = info["jira"]
                fixed = jira["fixed"]
                states = []
                if jira["after_fix"]:
                    states.append("still failing after the fix on " + counts_text(jira["after_fix"]) + ("" if jira["fix_checked"] else f" ({UNCHECKED})"))
                if jira["waiting_fix"]:
                    states.append("failing on " + counts_text(jira["waiting_fix"]) + ", which do not have the fix yet")
                if jira["before_fix"]:
                    states.append("also failed before the fix reached the branch: " + before_fix_text(jira))
                detail = ", ".join([f"closed Fixed {fixed['resolutiondate'][:10]}"] + states)
                git = jira["git"]
                if git:
                    detail += (f"; fix commit {nm_fix_commit_text(git)}; merged to {', '.join(git['merged_to']) or '-'}; "
                               f"not merged to {', '.join(git['not_merged_to']) or '-'}")
                if fixed["via"].startswith("builder OS"):
                    detail += f"; found by {fixed['via']} (the failures sit on {' / '.join(info['platforms'])} builders), the ticket does not name this test"
                mdev, summary = ticket_link(fixed["key"]), fixed["summary"]
            if record and record["pr"]:
                mdev += f" / [PR #{record['pr']['number']}]({record['pr']['url']})"
            rows.append([f"`{info['test']}`", mdev, summary, detail, branches_text(info)])
        blocks += [("h2", "Fixed in Jira but still failing"),
                   ("p", "A fix is pushed to the oldest branch it applies to and merged up from there, often days later. A test that still fails on a "
                         "branch the fix has not reached yet is listed with the pull request and the ticket of the fix, and needs no bug."),
                   ("table", ["Test", "MDEV / PR", "Summary", "Fix state", "Failing branches"], rows)]
    if cats.get("fixed_since"):
        rows = []
        for info in cats["fixed_since"]:
            jira = info["jira"]
            fixed, git = jira["fixed"], jira["git"]
            detail = (f"failed on builds without the fix: {before_fix_text(jira)}; closed Fixed {fixed['resolutiondate'][:10]}; "
                      f"fix commit {nm_fix_commit_text(git)}; merged to {', '.join(git['merged_to']) or '-'}; "
                      f"not merged to {', '.join(git['not_merged_to']) or '-'}")
            if fixed["via"].startswith("builder OS"):
                detail += f"; found by {fixed['via']} (the failures sit on {' / '.join(info['platforms'])} builders), the ticket does not name this test"
            rows.append([f"`{info['test']}`", ticket_link(fixed["key"]), fixed["summary"], detail, branches_text(info)])
        blocks += [("h2", "Fixed in Jira, failed only before the fix reached the branch"),
                   ("p", "A fix reaches a branch by a merge-up, often days after its MDEV is closed. These failures ran on builds whose commit does not "
                         "contain the fix commit (GitHub compare), and the branch has the fix now: nothing is left to file for them. "
                         "A failure on a build that has the fix would be listed under \"Fixed in Jira but still failing\"."),
                   ("table", ["Test", "MDEV", "Summary", "Fix state", "Failing branches"], rows)]
    if cats.get("open"):
        rows = []
        for info in cats["open"]:
            closed = [t for t in info["jira"]["tickets"] if t["status"] == "Closed"]
            jira = info["jira"]
            also = "; ".join(ticket_text(t) + (" still failing after the fix on " + ", ".join(sorted(jira["after_fix"], key=branch_order))
                                                + ("" if jira["fix_checked"] else f" ({UNCHECKED})")
                                                if t["via"] == "key in the test name" and jira["after_fix"] else "") for t in closed[:2])
            for t in [t for t in info["jira"]["tickets"] if t["status"] != "Closed"][:3]:
                rows.append([f"`{info['test']}`", ticket_link(t["key"]), t["status"], t["summary"], t["via"], also or "-"])
        blocks += [("h2", "Known, open MDEV"), ("table", ["Test", "MDEV", "Status", "Summary", "Found by", "Closed tickets of the same test"], rows)]
    blocks += [("h2", "Notes"), ("ul", ctx["notes"])]
    return blocks, {"headline": headline, "needs_bug": needs}


# ---------------------------------------------------------------------------------------------
# Rendering (the same blocks to Markdown and HTML)
# ---------------------------------------------------------------------------------------------
INLINE_REGEX = re.compile(r"(\[[^\]]+\]\(https?://[^)\s]+\)|`[^`]+`)")
# Inline styles only, no <style> block: the same document is the report.html file and the HTML body of the
# email, and mail clients drop or rewrite embedded style sheets
HTML_STYLES = {
    "body": "font-family:Arial,Helvetica,sans-serif;font-size:14px;color:#222;margin:0;padding:8px",
    "h1": "font-size:22px;margin:12px 0 8px",
    "h2": "font-size:18px;margin:18px 0 6px;border-bottom:1px solid #ddd;padding-bottom:3px",
    "h3": "font-size:15px;margin:14px 0 4px",
    "p": "margin:6px 0",
    "ul": "margin:6px 0 6px 20px;padding:0",
    "table": "border-collapse:collapse;margin:8px 0;font-size:13px",
    "th": "border:1px solid #bbb;padding:4px 8px;text-align:left;vertical-align:top;background:#eee",
    "td": "border:1px solid #bbb;padding:4px 8px;text-align:left;vertical-align:top",
    "pre": "background:#f6f6f6;padding:8px;font-size:12px;white-space:pre-wrap;word-break:break-all",
    "code": "background:#f0f0f0;padding:0 3px;font-family:Consolas,monospace;font-size:12px",
}


def tag(name: str, content: str) -> str:
    return f'<{name} style="{HTML_STYLES[name]}">{content}</{name}>'


def inline_html(text: str) -> str:
    out = []
    for token in INLINE_REGEX.split(text):
        link = re.fullmatch(r"\[([^\]]+)\]\((https?://[^)\s]+)\)", token)
        if link:
            out.append(f'<a href="{html.escape(link.group(2))}">{html.escape(link.group(1))}</a>')
        elif len(token) > 1 and token.startswith("`") and token.endswith("`"):
            out.append(tag("code", html.escape(token[1:-1])))
        else:
            out.append(html.escape(token))
    return "".join(out)


def render_md(blocks: list) -> str:
    out = []
    for block in blocks:
        kind = block[0]
        if kind == "title":
            out.append(f"# {block[1]}\n")
        elif kind == "h2":
            out.append(f"\n## {block[1]}\n")
        elif kind == "h3":
            out.append(f"\n### {block[1]}\n")
        elif kind == "p":
            out.append(block[1] + "\n")
        elif kind == "ul":
            out += [f"- {item}" for item in block[1]] + [""]
        elif kind == "pre":
            out += ["```text", block[1], "```", ""]
        elif kind == "table":
            cell = lambda s: re.sub(r"\s+", " ", s).replace("|", "\\|")
            out.append("| " + " | ".join(cell(h) for h in block[1]) + " |")
            out.append("|" + "---|" * len(block[1]))
            out += ["| " + " | ".join(cell(c) for c in row) + " |" for row in block[2]] + [""]
    return "\n".join(out)


def render_html(blocks: list) -> str:
    out = ["<!doctype html><html><head><meta charset='utf-8'><title>Weekly MTR failure report</title></head>",
           f'<body style="{HTML_STYLES["body"]}">']
    for block in blocks:
        kind = block[0]
        if kind == "title":
            out.append(tag("h1", inline_html(block[1])))
        elif kind in ("h2", "h3"):
            out.append(tag(kind, inline_html(block[1])))
        elif kind == "p":
            out.append(tag("p", inline_html(block[1])))
        elif kind == "ul":
            out.append(tag("ul", "".join(f"<li>{inline_html(i)}</li>" for i in block[1])))
        elif kind == "pre":
            out.append(tag("pre", html.escape(block[1])))
        elif kind == "table":
            rows = ["<tr>" + "".join(tag("th", inline_html(h)) for h in block[1]) + "</tr>"]
            rows += ["<tr>" + "".join(tag("td", inline_html(c)) for c in row) + "</tr>" for row in block[2]]
            out.append(tag("table", "".join(rows)))
    out.append("</body></html>")
    return "\n".join(out)


# ---------------------------------------------------------------------------------------------
# Email
# ---------------------------------------------------------------------------------------------
def send_mail(subject: str, body: str, dry_run: bool, html_path: Path | None = None) -> bool:
    """body is the plain-text part; html_path, when given, becomes the HTML part of the message."""
    if dry_run:
        log("email not sent (--no-email). Subject: " + subject + (f" (HTML part: {html_path})" if html_path else ""))
        print("-----\n" + body + "\n-----", flush=True)
        return True
    command = [sys.executable, str(EMAIL_SCRIPT), "--to", RECIPIENT, "--subject", subject, "--body-file", "-"]
    if html_path is not None:
        command += ["--html-file", str(html_path)]
    try:
        done = subprocess.run(command, input=body, text=True, encoding="utf-8", capture_output=True, timeout=180)
    except Exception as exc:
        log(f"email failed: {exc!r}")
        return False
    log("email: " + ((done.stdout or done.stderr).strip().splitlines() or ["(no output)"])[-1])
    return done.returncode == 0


def alert_body(run_dir: Path, from_date: str, until_date: str, summary: dict, row_files: list[str]) -> str:
    lines = [
        f"The weekly MTR failure report {LABEL} ({', '.join(SUITE_GROUPS)}; {until_date} to {from_date}, UTC) is ready on {socket.gethostname()}.",
        "The full report is the HTML part of this email (switch to the HTML view if you only see this text).",
        "",
        f"Report folder: {run_dir}/",
        "  report.md    - read in a terminal or an editor",
        "  report.html  - the same report as in this email, for a browser (copy it to your computer first)",
    ] + [f"  {name} - every failing run of the window" for name in row_files] + [""] + summary["headline"]
    return "\n".join(lines) + "\n"


def failure_body(run_dir: Path, from_date: str, reason: str) -> str:
    tail = ""
    err = run_dir / "pull_stderr.txt"
    if err.exists():
        tail = "\n".join(err.read_text(encoding="utf-8", errors="replace").splitlines()[-20:])
    return (f"The weekly MTR failure report {LABEL} ({', '.join(SUITE_GROUPS)}; {from_date}) did not complete on {socket.gethostname()}.\n\n"
            f"What failed: {reason}\nRun folder: {run_dir}/\nLog: {run_dir}/run.log (and the cron log {REPORT_ROOT}/{LABEL}/cron.log)\n\n"
            f"Last lines of the report script's stderr:\n{tail or '(none)'}\n")


# ---------------------------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------------------------
def build(args, run_dir: Path, from_date: str, until_date: str) -> tuple[dict, list[str]]:
    if args.reuse_dir:
        source = Path(args.reuse_dir)
        log(f"reusing the finished pull in {source}")
        for name, target in (("stdout_1.txt", "pull_stdout.txt"), ("stderr_1.txt", "pull_stderr.txt")):
            shutil.copy(source / name, run_dir / target)
        for path in source.glob("test_failures_*.json"):
            shutil.copy(path, run_dir / path.name)
    else:
        run_pull(run_dir, from_date, until_date)
    pooled = parse_pooled((run_dir / "pull_stdout.txt").read_text(encoding="utf-8", errors="replace"))
    rows = load_rows(run_dir)
    if not rows:
        raise StepError("the pull produced no rows file")
    rows_by_test: dict[str, list[dict]] = {}
    for row in rows:
        rows_by_test.setdefault(row["test_name"], []).append(row)
    release = [r for r in rows if VERSION_REGEX.match(r["branch"])]
    log(f"rows: {len(rows)} on all branches, {len(release)} on release branches")

    ranked = list(pooled.get("top_fail_tests_all_suites") or [])
    # Two fixes of one test: the one resolved last counts, and the pull script lists it first
    not_merged = {rec["test_name"]: rec for rec in reversed(pooled.get("not_merged_to_all_yet") or [])}
    ranked += [rec for rec in not_merged.values() if rec["test_name"] not in {e["test_name"] for e in ranked}]
    infos = [analyse(entry, rows_by_test) for entry in ranked]
    for info in infos:
        info["not_merged"] = not_merged.get(info["test"])
    infos.sort(key=lambda i: (-i["failures"], i["test"]))
    notes = []
    for number, info in enumerate(infos, 1):
        log(f"jira lookup {number}/{len(infos)}: {info['test']}")
        info["jira"] = lookup_jira(info, rows_by_test)
        if info["jira"]["failed"]:
            notes.append(f"Jira lookup problem for {info['test']}: {'; '.join(info['jira']['errors'])}")
        if info["failures"] != info["release_rows"]:
            notes.append(f"{info['test']}: the ranking counts {info['failures']} failures, the rows file has {info['release_rows']} release-branch rows.")
    # One note per ticket and reason, not per test: a spent GitHub quota would otherwise repeat for every row
    git_errors: dict[tuple[str, str], list[str]] = {}
    for info in infos:
        if info["jira"]["git_error"]:
            git_errors.setdefault((info["jira"]["git_key"], info["jira"]["git_error"]), []).append(info["test"])
    for (key, error), tests in git_errors.items():
        notes.append(f"Git check of {key} failed for {len(tests)} test(s), e.g. {tests[0]}: {error}. The failing builds were not (all) compared with the fix: those rows go by Jira's dates, one listed as needing a bug may only be waiting for this fix, and one listed as not merged up fully may also fail with the fix in."
                     + (" Set GITHUB_TOKEN (or GH_TOKEN) in the crontab to lift GitHub's 60 requests an hour." if "rate limit" in error else ""))
    pr_errors: dict[str, list[str]] = {}
    for info in infos:
        if info["jira"]["pr_error"]:
            pr_errors.setdefault(info["jira"]["pr_error"], []).append(info["test"])
    for error, tests in pr_errors.items():
        notes.append(f"The pull request of the fix was not looked up for {len(tests)} test(s), e.g. {tests[0]}: {error}. Those rows name the fix commit instead."
                     + (" Set GITHUB_TOKEN (or GH_TOKEN) in the crontab to lift GitHub's 60 requests an hour." if "rate limit" in error else ""))

    stderr_lines = [l for l in (run_dir / "pull_stderr.txt").read_text(encoding="utf-8", errors="replace").splitlines() if l.strip() and not l.startswith("Wrote ")]
    notes += [f"Report script warning: {l}" for l in stderr_lines[:10]]
    head = subprocess.run(["git", "-C", str(REPO), "rev-parse", "--short", "HEAD"], capture_output=True, text=True).stdout.strip()
    notes += [f"mariadb-qa commit {head or 'unknown'} on {socket.gethostname()}.",
              "Jira lookups are read-only; a ticket counts as a match when its title names the test as a whole test name (suite.test or the bare test name: galera.galera_wan is not galera.galera_wan_restart_sst), and its text holds this failure line. "
              "A title match whose text lacks the failure line is listed as only mentioned. "
              "A ticket of another test that has this failure line in its title is no match: the test needs a bug, and the report names such open tickets only as a hint. A test whose failures sit on a few platforms that few tickets mention is also looked up by platform (a ticket fixed shortly before the first failure). "
              "For a fixed ticket GitHub says which branches have the fix: its commit (the MDEV key in the subject, on the oldest Fix Version/s branch) is compared with every branch head, as Jira's Fix Version/s say where a fix is meant to go and not where it has got to. "
              "It is compared with the commit of every failing build too: a failure dated after the ticket was resolved counts as still failing after the fix only when its build contains the fix commit, as a fix reaches a branch by a merge-up, often days after the ticket is closed. "
              "For a test named after its own MDEV that fix is the one of the latest closed ticket whose text holds the failure line (the own ticket, a follow-up found by the test name, or one the own ticket relates to), the own ticket's fix only when none does. "
              f"Any test also gets that check for a closed ticket whose text holds the failure line and that was resolved no more than {UNMERGED_FIX_DAYS} days before the first failure, whatever the date of the failures (a test fixed in the middle of the window has none after the fix): "
              "the ticket explains the failures that wait for the merge-up to a branch (\"Fix (PR, MDEV) not merged up fully to ...\", the pull request from GitHub) and those on builds without the fix that the branch has now (\"failed before the fix reached the branch\"). "
              "A ticket found that way is never an alert: when a failing build has the fix, or GitHub cannot compare one, it explains nothing and the test is listed as needing a bug. "
              "A fix that the pull script lists as not merged everywhere is checked as well: when a failing build has it, the test is listed under its open ticket, or as needing a bug, with the branches that fail with the fix in. "
              "A closed ticket is a link only through such a fix: a test whose only tickets are closed, with their fixes merged up everywhere and no failing build without the fix, is listed as needing a bug. "
              "Generated without an AI step."]
    ctx = {"infos": infos, "from_date": from_date, "until_date": until_date, "notes": notes, "run_dir": run_dir,
           "rows_all": len(rows), "rows_release": len(release),
           "tests_all": len({r["test_name"] for r in rows}), "tests_release": len({r["test_name"] for r in release})}
    blocks, summary = build_blocks(ctx)
    (run_dir / "report.md").write_text(render_md(blocks), encoding="utf-8")
    (run_dir / "report.html").write_text(render_html(blocks), encoding="utf-8")
    row_files = compress_rows(run_dir)
    log(f"report written to {run_dir}")
    return summary, row_files


def main() -> int:
    global RUN_LOG, REPORT_ROOT, LABEL
    parser = argparse.ArgumentParser(description="Weekly MTR failure report")
    parser.add_argument("--label", default=LABEL)
    parser.add_argument("--suite-groups", default=",".join(SUITE_GROUPS))
    parser.add_argument("--no-email", action="store_true")
    parser.add_argument("--reuse-dir")
    parser.add_argument("--from-date")
    parser.add_argument("--until-date")
    parser.add_argument("--report-root")
    args = parser.parse_args()

    if args.report_root:
        REPORT_ROOT = Path(args.report_root)
    if not re.fullmatch(r"[\w-]+", args.label):
        parser.error("--label may only hold letters, digits, _ and -")
    LABEL = args.label
    SUITE_GROUPS[:] = [g.strip() for g in args.suite_groups.split(",") if g.strip()]
    if not SUITE_GROUPS:
        parser.error("--suite-groups is empty")
    today = datetime.now(timezone.utc).date()
    from_date = args.from_date or today.isoformat()
    until_date = args.until_date or (today - timedelta(days=WINDOW_DAYS)).isoformat()
    job_dir = REPORT_ROOT / LABEL
    run_dir = job_dir / from_date
    run_dir.mkdir(parents=True, exist_ok=True)
    RUN_LOG = run_dir / "run.log"

    lock = open(job_dir / ".lock", "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        log("another run holds the lock, exiting")
        return 3
    log(f"start: {LABEL} ({','.join(SUITE_GROUPS)}), window {until_date} to {from_date}, folder {run_dir}")
    try:
        summary, row_files = build(args, run_dir, from_date, until_date)
    except Exception as exc:
        reason = str(exc) if isinstance(exc, StepError) else f"{type(exc).__name__}: {exc}"
        log("FAILED: " + reason)
        if not isinstance(exc, StepError):
            log(traceback.format_exc())
        send_mail(f"[MTR weekly] FAILED {LABEL} {from_date}", failure_body(run_dir, from_date, reason), args.no_email)
        return 1
    subject = (f"[MTR weekly] {LABEL} {until_date} to {from_date}: report ready "
               f"({len(summary['needs_bug'])} without an MDEV)")
    send_mail(subject, alert_body(run_dir, from_date, until_date, summary, row_files), args.no_email, run_dir / "report.html")
    log("done")
    return 0


if __name__ == "__main__":
    sys.exit(main())
