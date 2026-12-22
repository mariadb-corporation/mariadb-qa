#!/bin/bash
# Create a bug ticket on the MariaDB Jira (mariadb.atlassian.net) via the REST API.
# Scope: public generic bugs (crash / assert / UB / ASAN), and with
# --security-bug a developer-only ticket whose comments are developer-only too.
# No credentials live in this script or the repo. An Atlassian API token is read
# from $JIRA_PAT, else from a chmod-600 file under ~/.config, and the account
# email from $JIRA_EMAIL, else from a file beside it. On first use the script
# guides token creation and stores both securely.

set -euo pipefail

JIRA_URL="${JIRA_URL:-https://mariadb.atlassian.net}"
CRED_FILE="${JIRA_PAT_FILE:-$HOME/.config/mariadb-qa/jira.pat}"
EMAIL_FILE="${JIRA_EMAIL_FILE:-$HOME/.config/mariadb-qa/jira.email}"
USERS_FILE="${JIRA_USERS_FILE:-$HOME/.config/mariadb-qa/jira_users.tsv}"

PROJECT="MDEV"
ISSUETYPE="Bug"
SUMMARY=""
DESCRIPTION=""
DESC_FILE=""
PRIORITY=""
ENVIRONMENT=""
EXTRA_FILE=""
COMMENT_KEY=""
COMMENT_ID=""
LINK_KEY=""
EDIT_KEY=""
CLOSE_KEY=""
RESOLUTION=""
BUG_CATEGORY=""
WORKLOG_KEY=""
TIME_SPENT=""
STARTED=""
LINK_TYPE="Relates"
LINK_REVERSE=0
ASSIGNEE=""
DRY_RUN=0
ASSUME_YES=0
ONELINE=0
MODE="create"
MODE_FLAG=""
LINK_TYPE_SET=0
WHOAMI=""
PAT=""
EMAIL=""
SEC_BUG=0
DEV_ONLY=0
SEC_LEVEL_ID="${JIRA_SEC_LEVEL_ID:-10000}"
SEC_LEVEL_NAME="${JIRA_SEC_LEVEL_NAME:-Developers}"
SEC_ROLE="${JIRA_SEC_ROLE:-Developers}"
DEDUP_SINCE=""
DEDUP_SINCE_S=""

declare -a AFFECTS=() FIXINS=() COMPONENTS=() LABELS=() RELATES=() ESVERS=() SEC_COMMENTS=() DEDUP_JQL=()
declare -a SUPPORT_IDS=()
declare -a AFFECTS_DEL=() FIXINS_DEL=() ESVERS_DEL=()

die() { echo "ERROR: $*" >&2; exit 1; }

# Guard a flag that takes a value: need "$@" from inside its case branch.
need() {
  [ "$#" -ge 2 ] || die "$1 requires a value (see --help)"
  case "$2" in --dry-run|-y|--yes) die "$1 requires a value, not $2 (see --help)" ;; esac
}

# Guard against two mode flags in one call.
mode_once() {
  [ -z "$MODE_FLAG" ] || die "one mode at a time: $MODE_FLAG and $1 both given"
  MODE_FLAG="$1"; MODE="$2"
}

# Guard against posting a file path instead of the file.
#
# -d takes the text itself, --description-file takes a file to read. Giving a
# path to -d posts the path as the body, which has reached a live ticket twice.
# Both tells of that mistake are refused here: a body starting with "/", and a
# body of one single line. Neither shape is what a real report or comment looks
# like. --oneline is the deliberate override when such a body is truly wanted.
# A work log text is often one line, so its caller passes 1 as the third
# argument to allow that, and the slash check still runs.
check_body() {
  local what="$1" body="$2" one_ok="${3:-0}" first
  if [ "$ONELINE" = 1 ]; then return 0; fi
  first="${body%%$'\n'*}"
  if [ "${body#/}" != "$body" ]; then
    if [ -f "$first" ]; then
      die "$what starts with \"/\" and names an existing file. To post what that file holds use: --description-file $first"
    fi
    die "$what starts with \"/\", the shape of a path passed to -d by mistake. Use --description-file to post a file, or --oneline if the text really starts with a slash."
  fi
  if [ "$body" = "$first" ] && [ "$one_ok" != 1 ]; then
    die "$what is a single line. To post a file, use --description-file FILE. If one line really is the whole body, pass --oneline."
  fi
}

usage() {
  cat <<EOF
Usage: log_jira_ticket.sh [MODE] [options]

Modes:
  (default)          Create a ticket (public, generic bug)
  --login            (Re)authenticate and store an API token and the account email
  --whoami           Print the authenticated Jira account
  --createmeta       List required fields for --project / --type
  --comment KEY      Add a comment to issue KEY. A comment held in a file is
                       posted with --description-file FILE; -d is for text.
                       Add --dev-only to restrict it to the $SEC_ROLE role
                       Add --comment-id ID to replace the text of comment ID
                       instead (the number in focusedCommentId=ID). It shows
                       the change first, keeps who can see the comment, and
                       reads the text back after
  --worklog KEY      Add a work log (timesheet) entry to issue KEY:
                       --worklog KEY --time-spent '1h 30m' [--started TIME] [-d TEXT | --description-file F]
                       --time-spent takes the Jira units w, d, h and m.
                       --started is when the work began, in any form date -d
                       reads, e.g. '2026-11-09 07:00'. A time with no offset is
                       read in this machine's time zone. The default is now.
                       The text is optional and may be one line.
                       The remaining estimate on KEY is left as it is.
  --link KEY         Link KEY to related issues: --link KEY --relates OTHER [--relates ...] [--link-type Relates] [--reverse]
                       Default reads "OTHER <type-inward> KEY" (e.g. PartOf: "OTHER is part of KEY");
                       --reverse flips to "OTHER <type-outward> KEY" (e.g. PartOf: "OTHER includes KEY").
                       Valid --link-type values: Blocks, Duplicate, "Issue split", PartOf,
                       Problem/Incident ("is caused by" / "causes"), Relates. An unknown
                       value is rejected; the list is read back from the server.
  --edit KEY         Change versions, labels, the priority, the title and/or the description on an EXISTING issue. Adding is additive,
                     so what is already there stays; a --remove- option takes one value off:
                       --edit KEY --affects-version 13.0 [--affects-version 13.1] [--fix-version 13.0] [--es-version 13.0]
                       --edit KEY --label corruption [--label security]
                       --edit KEY --label corruption --affects-version 13.1   (versions + labels combinable)
                       --edit KEY --remove-fix-version N/A --fix-version 13.0  (replace a placeholder)
                       --edit KEY -s 'New title'                               (set the title)
                       --edit KEY --priority Critical                          (set the priority)
                       --edit KEY --description-file F                         (replace the description with F)
                       --edit KEY --security-bug                               (set the security level $SEC_LEVEL_NAME, then read it back)
                       --edit KEY --support-case-id 263733                     (add a support case number to Support case ID)
                       --edit KEY --support-case-id 13.2V1                     (or a release tag: fix before the first 13.2 release)
                       --remove-affects-version V / --remove-es-version V / --remove-fix-version V
                     Use mainline X.Y names only (13.0, not 13.0.1).
                     An out-of-support version is refused for Affects CS and Fix, see below.
  --close KEY        Close issue KEY: --close KEY --resolution NAME [--fix-version V] [--bug-category CAT]
                       NAME is one the close step offers, e.g. Duplicate, Fixed, "Not a Bug",
                       "Cannot Reproduce". The list is read from the server; an unknown
                       name is rejected. For a duplicate, add the link with --link first.
                       The close step can require a Fix Version (a release such as 11.8.6,
                       or N/A) and a Bug Category; Jira names a missing one. --fix-version
                       replaces the Fix Version/s. CAT is checked like NAME. Duplicate sets
                       Fix Version N/A and Bug Category 'Not for Release Notes' by default.
                       A ticket in Needs Feedback first takes the step Provide feedback,
                       to Open; the close step is read after that.

Create options:
  -p, --project KEY        Project key (default: MDEV; also MENT)
  -t, --type NAME          Issue type (default: Bug)
  -s, --summary TEXT       Issue summary  (required)
  -d, --description TEXT   Description in Jira wiki markup. A Markdown code block,
                           as ~/b, ~/stack and ~/tt print it, is turned into a
                           wiki block. TEXT is the body itself, never a path - to
                           post a file use --description-file.
      --description-file F  Read description from file (e.g. comment_1.txt)
      --oneline            Allow a body that is one line, or starts with "/".
                           Both are refused by default: that is what a path
                           passed to -d by mistake looks like.
      --affects-version V  Affects Version/s - CS (repeatable)
      --es-version V       Affects ES Version/s - Enterprise (repeatable)
      --fix-version V      Fix Version/s (repeatable)
                           Affects CS and Fix refuse an out-of-support version. The
                           project renames a branch at end of life to "<version>(EOL)",
                           and that list is what the check reads, so it stays current.
                           Affects ES is not checked against it: an ES branch keeps
                           its own support dates, so ES 10.6 is current while CS 10.6
                           is not.
  -c, --component NAME     Component (repeatable)
  -l, --label NAME         Label (repeatable)
      --priority NAME      Priority name
      --assignee USER      Assignee: a user name of the old jira.mariadb.org (e.g.
                           psergei), found in the user map below, an account ID,
                           or a display name the project can assign
      --environment TEXT   Environment field
      --json-extra FILE    Merge extra "fields" JSON (custom fields)
      --dedup-jql JQL      A duplicate search, run again right before the create
                           (repeatable, at least one required). A search URL, as
                           ~/tt prints it, works too. An ORDER BY clause is dropped.
      --dedup-since TIME   When those searches were last read in full, with its
                           time zone, as date --iso-8601=seconds prints it
                           (required). A ticket created since then that a search
                           finds stops the create, and nothing is posted.
      --dry-run            Print the payload/preview, do not POST. No auth needed,
                           except --link, which reads the link types from the server,
                           --comment-id, which reads the comment, and --close, which
                           reads the close step and its resolutions.
                           With a stored token it runs the duplicate searches too.
  -y, --yes                Skip the 3x confirmation (for automation)
  -h, --help               This help

Security bug options:
      --security-bug       File a developer-only security ticket: security level
                           $SEC_LEVEL_NAME (id $SEC_LEVEL_ID). The description defaults to
                           the summary, and is public once the level comes off: give a few
                           lines with no attack detail in --description-file.
                           With --edit KEY: set that level on an existing issue.
      --sec-comment FILE   Comment file to post after create, visible to the
                           $SEC_ROLE role only (repeatable, posted in order).
                           Needs --security-bug. Typical order:
                             --sec-comment comment_1.txt
                             --sec-comment comment_2.txt
                             --sec-comment comment_3.txt
                           After posting, the level and every comment's
                           visibility are read back and checked.
      --dev-only           With --comment KEY: restrict that comment to $SEC_ROLE

Auth:
  Token order: \$JIRA_PAT, then $CRED_FILE
  Email order: \$JIRA_EMAIL, then $EMAIL_FILE
  Base URL:    \$JIRA_URL (default $JIRA_URL)

Users:
  The user map holds a user name of the old jira.mariadb.org and its account ID,
  one "name<TAB>account ID<TAB>display name" line each:
    $USERS_FILE
  It serves --assignee, and turns a [~name] mention in a body into
  [~accountid:ID], the form this Jira needs.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --login|--auth) mode_once "$1" login ;;
    --whoami) mode_once "$1" whoami ;;
    --createmeta) mode_once "$1" createmeta ;;
    --comment) need "$@"; mode_once "$1" comment; COMMENT_KEY="$2"; shift ;;
    --comment-id) need "$@"; COMMENT_ID="$2"; shift ;;
    --link) need "$@"; mode_once "$1" link; LINK_KEY="$2"; shift ;;
    --edit) need "$@"; mode_once "$1" edit; EDIT_KEY="$2"; shift ;;
    --close) need "$@"; mode_once "$1" close; CLOSE_KEY="$2"; shift ;;
    --resolution) need "$@"; RESOLUTION="$2"; shift ;;
    --bug-category) need "$@"; BUG_CATEGORY="$2"; shift ;;
    --worklog) need "$@"; mode_once "$1" worklog; WORKLOG_KEY="$2"; shift ;;
    --time-spent) need "$@"; TIME_SPENT="$2"; shift ;;
    --started) need "$@"; STARTED="$2"; shift ;;
    --relates) need "$@"; RELATES+=("$2"); shift ;;
    --link-type) need "$@"; LINK_TYPE="$2"; LINK_TYPE_SET=1; shift ;;
    --reverse) LINK_REVERSE=1 ;;
    -p|--project) need "$@"; PROJECT="$2"; shift ;;
    -t|--type) need "$@"; ISSUETYPE="$2"; shift ;;
    -s|--summary) need "$@"; SUMMARY="$2"; shift ;;
    -d|--description) need "$@"; DESCRIPTION="$2"; shift ;;
    --description-file) need "$@"; DESC_FILE="$2"; shift ;;
    --affects-version) need "$@"; AFFECTS+=("$2"); shift ;;
    --es-version) need "$@"; ESVERS+=("$2"); shift ;;
    --fix-version) need "$@"; FIXINS+=("$2"); shift ;;
    --remove-affects-version) need "$@"; AFFECTS_DEL+=("$2"); shift ;;
    --remove-es-version) need "$@"; ESVERS_DEL+=("$2"); shift ;;
    --remove-fix-version) need "$@"; FIXINS_DEL+=("$2"); shift ;;
    -c|--component) need "$@"; COMPONENTS+=("$2"); shift ;;
    -l|--label) need "$@"; LABELS+=("$2"); shift ;;
    --support-case-id) need "$@"; SUPPORT_IDS+=("$2"); shift ;;
    --priority) need "$@"; PRIORITY="$2"; shift ;;
    --assignee) need "$@"; ASSIGNEE="$2"; shift ;;
    --environment) need "$@"; ENVIRONMENT="$2"; shift ;;
    --json-extra) need "$@"; EXTRA_FILE="$2"; shift ;;
    --security-bug) SEC_BUG=1 ;;
    --sec-comment) need "$@"; SEC_COMMENTS+=("$2"); shift ;;
    --dedup-jql) need "$@"; DEDUP_JQL+=("$2"); shift ;;
    --dedup-since) need "$@"; DEDUP_SINCE="$2"; shift ;;
    --dev-only) DEV_ONLY=1 ;;
    --oneline) ONELINE=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -y|--yes) ASSUME_YES=1 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown argument: $1 (see --help)" ;;
  esac
  shift
done

# Reject an option that belongs to another mode, rather than ignoring it.
if [ "$MODE" != "link" ]; then
  [ "${#RELATES[@]}" -eq 0 ] || die "--relates is only valid with --link"
  [ "$LINK_REVERSE" = 0 ]    || die "--reverse is only valid with --link"
  [ "$LINK_TYPE_SET" = 0 ]   || die "--link-type is only valid with --link"
fi
if [ "$MODE" != "comment" ]; then
  [ "$DEV_ONLY" = 0 ] || die "--dev-only is only valid with --comment"
  [ -z "$COMMENT_ID" ] || die "--comment-id is only valid with --comment"
fi
if [ "$MODE" != "close" ]; then
  [ -z "$RESOLUTION" ]   || die "--resolution is only valid with --close"
  [ -z "$BUG_CATEGORY" ] || die "--bug-category is only valid with --close"
fi
if [ "$MODE" != "worklog" ]; then
  [ -z "$TIME_SPENT" ] || die "--time-spent is only valid with --worklog"
  [ -z "$STARTED" ]    || die "--started is only valid with --worklog"
fi
if [ "$MODE" != "create" ]; then
  [ "$SEC_BUG" = 0 ] || [ "$MODE" = "edit" ] || die "--security-bug is only valid when creating or editing an issue"
  [ "${#SEC_COMMENTS[@]}" -eq 0 ] || die "--sec-comment is only valid when creating an issue"
  [ "${#DEDUP_JQL[@]}" -eq 0 ]    || die "--dedup-jql is only valid when creating an issue"
  [ -z "$DEDUP_SINCE" ]           || die "--dedup-since is only valid when creating an issue"
fi

command -v jq >/dev/null || die "jq is required"
command -v curl >/dev/null || die "curl is required"

# Authenticated curl: the email and token are fed via a -K config built by the
# printf builtin, so they never appear in argv / ps.
# At times a new connection from this box to Jira does not open. So a connection
# gets 10 seconds to open, and a call that could not connect is made again, up
# to 6 tries, after a wait that grows to 30 seconds. Such a call sent nothing, so
# a POST or a PUT is safe to make again too. "Could not connect" is curl exit 7,
# or exit 28, which is a connect timeout only while curl has no --max-time. Only
# the output and the error message of the last try reach the caller
jira_curl() {
  local waits=(5 10 20 30 30) try out rc err
  err="$(mktemp)"
  for try in 1 2 3 4 5 6; do
    rc=0
    out="$(curl -sS --connect-timeout 10 -K <(printf 'user = "%s:%s"\n' "$EMAIL" "$PAT") "$@" 2> "$err")" || rc=$?
    [ "$rc" = 7 ] || [ "$rc" = 28 ] || break
    [ "$try" = 6 ] || sleep "${waits[try - 1]}"
  done
  cat "$err" >&2
  rm -f "$err"
  printf '%s' "$out"
  return "$rc"
}

load_pat() {
  EMAIL="${JIRA_EMAIL:-}"
  if [ -z "$EMAIL" ] && [ -f "$EMAIL_FILE" ]; then EMAIL="$(< "$EMAIL_FILE")"; fi
  [ -n "$EMAIL" ] || return 1
  if [ -n "${JIRA_PAT:-}" ]; then PAT="$JIRA_PAT"; return 0; fi
  if [ -f "$CRED_FILE" ]; then PAT="$(< "$CRED_FILE")"; [ -n "$PAT" ] && return 0; fi
  return 1
}

# Jira Cloud answers a wrong or missing token as anonymous: a search gives no
# issues and no error, and an issue read gives 404. Only /myself gives 401, so
# check the login here before a read is trusted
whoami_check() {
  local resp code body
  resp="$(jira_curl -H 'Accept: application/json' -w $'\n%{http_code}' "$JIRA_URL/rest/api/2/myself")" || return 2
  code="${resp##*$'\n'}"; body="${resp%$'\n'*}"
  [ "$code" = "200" ] || { echo "Auth check failed (HTTP $code): $body" >&2; return 1; }
  WHOAMI="$(printf '%s' "$body" | jq -r '"\(.displayName) <\(.emailAddress // .accountId)>"')"
  return 0
}

prompt_and_store_pat() {
  { : < /dev/tty; } 2>/dev/null || die "No terminal to read the token. Store it once from a terminal, or set JIRA_PAT_FILE and JIRA_EMAIL_FILE."
  cat >&2 <<EOF

No Jira credentials stored yet.

Create an API token (one time, in a browser logged into Atlassian):
  1. Open  https://id.atlassian.com/manage-profile/security/api-tokens
  2. "Create API token" -> name it (e.g. mariadb-qa-cli) -> pick an expiry
  3. Copy the token (shown once)
The token works together with the email address of your Atlassian account.
EOF
  local token email
  read -rp "Atlassian account email: " email < /dev/tty
  [ -n "$email" ] || die "Empty email."
  read -rsp "Paste API token (input hidden): " token < /dev/tty; echo >&2
  [ -n "$token" ] || die "Empty token."
  EMAIL="$email"; PAT="$token"
  whoami_check || die "Token rejected by $JIRA_URL."
  mkdir -p "$(dirname "$CRED_FILE")" "$(dirname "$EMAIL_FILE")"
  chmod 700 "$(dirname "$CRED_FILE")" 2>/dev/null || true
  rm -f "$CRED_FILE" "$EMAIL_FILE"
  ( umask 077; printf '%s' "$token" > "$CRED_FILE"; printf '%s\n' "$email" > "$EMAIL_FILE" )
  chmod 600 "$CRED_FILE" "$EMAIL_FILE"
  echo "Stored the token at $CRED_FILE and the email at $EMAIL_FILE (chmod 600)." >&2
  echo "Authenticated as: $WHOAMI" >&2
}

# The user map: a name of the old jira.mariadb.org -> its account ID here
user_id() {
  [ -f "$USERS_FILE" ] || return 1
  awk -F'\t' -v n="$1" '!/^#/ && tolower($1) == tolower(n) { print $2; f = 1; exit } END { exit !f }' "$USERS_FILE"
}

# ~/b, ~/stack, ~/tt and the matrix scripts print Markdown, as the Jira Cloud editor reads
# pasted text as Markdown, but the REST API used here takes wiki markup. So turn each Markdown
# code block into a {code} or {noformat} block, with a bold line right above it as its title.
# All other text stays as it is, also a Markdown fence inside a wiki block
md_blocks_to_wiki() {
  printf '%s\n' "$1" | awk '
    # Print a bold line that is not the title of a block after all
    function flush() { printf "%s", held; held = title = "" }
    # Set wiki to the macro that closes the wiki block still open after s
    function track(s,   p) {
      gsub(/\\\{/, "", s)
      while (1) {
        if (wiki == "") {
          if (!match(s, /\{(code|noformat)(:[^}]*)?\}/)) return
          wiki = substr(s, RSTART, 5) == "{code" ? "{code}" : "{noformat}"
          s = substr(s, RSTART + RLENGTH)
        } else {
          if (!(p = index(s, wiki))) return
          s = substr(s, p + length(wiki))
          wiki = ""
        }
      }
    }
    fence != "" {
      if ($0 == "```") { print fence; fence = "" } else print
      next
    }
    wiki == "" && /^```[a-z]*$/ {
      lang = substr($0, 4)
      fence = lang == "" ? "{noformat}" : "{code}"
      attr = lang (lang != "" && title != "" ? "|" : "") (title != "" ? "title=" title : "")
      print substr(fence, 1, length(fence) - 1) (attr != "" ? ":" attr : "") "}"
      held = title = ""
      next
    }
    title != "" && $0 == "" && held !~ /\n\n$/ { held = held "\n"; next }
    { flush() }
    wiki == "" && /^\*\*.+\*\*$/ { held = $0 "\n"; title = substr($0, 3, length($0) - 4); next }
    { track($0); print }
    END { flush(); if (fence != "") print fence }
  '
}

# Turn each [~name] mention of a mapped user into [~accountid:ID]; this Jira
# shows a [~name] mention as plain text. A name not in the map is left as it is,
# with a warning, as [~ can also be part of code
map_mentions() {
  local body="$1" out="" rest n id
  rest="$body"
  while [[ "$rest" =~ \[~([^]:]+)\] ]]; do
    n="${BASH_REMATCH[1]}"
    out+="${rest%%"${BASH_REMATCH[0]}"*}"
    rest="${rest#*"${BASH_REMATCH[0]}"}"
    if id="$(user_id "$n")"; then
      out+="[~accountid:$id]"
    else
      echo "WARNING: [~$n] is not in $USERS_FILE, so it is posted as it is, and does not mention anyone." >&2
      out+="[~$n]"
    fi
  done
  printf '%s' "$out$rest"
}

# --assignee: a mapped name, an account ID, or a display name the project can assign
resolve_assignee() {
  local a="$1" proj="$2" hits n
  if user_id "$a"; then return 0; fi
  if [[ "$a" =~ ^([0-9a-f]{24}|[0-9]+:[0-9a-f-]{36})$ ]]; then printf '%s\n' "$a"; return 0; fi
  load_pat || die "--assignee $a: not in $USERS_FILE, and no token to look it up."
  whoami_check || die "--assignee $a: not in $USERS_FILE, and the Jira login check failed, so it cannot be looked up."
  hits="$(jira_curl -G -H 'Accept: application/json' --data-urlencode "project=$proj" \
    --data-urlencode "query=$a" --data-urlencode 'maxResults=50' "$JIRA_URL/rest/api/2/user/assignable/search")" \
    || die "Cannot reach $JIRA_URL to look up --assignee $a."
  hits="$(printf '%s' "$hits" | jq -c --arg a "$a" 'if type == "array" then [.[] | select(.active and ((.displayName | ascii_downcase) == ($a | ascii_downcase)))] else [] end')"
  n="$(printf '%s' "$hits" | jq 'length')"
  [ "$n" = 1 ] || die "--assignee $a: $n active users in $proj have that display name. Use a name from $USERS_FILE or an account ID."
  printf '%s' "$hits" | jq -r '.[0].accountId'
}

require_auth() {
  if [ "$MODE" = "login" ]; then PAT=""; prompt_and_store_pat; return; fi
  if ! load_pat; then prompt_and_store_pat; return; fi
  local rc=0
  whoami_check || rc=$?
  [ "$rc" != 2 ] || die "Could not reach $JIRA_URL. The stored token is kept; run the command again."
  [ "$rc" = 0 ] || { echo "Stored token invalid or expired; re-authenticating." >&2; prompt_and_store_pat; }
}

# Post one comment file, visible to the $SEC_ROLE role only.
post_dev_comment() {
  local key="$1" file="$2" payload resp code cbody
  payload="$(jq -n --arg b "$(map_mentions "$(md_blocks_to_wiki "$(< "$file")")")" --arg r "$SEC_ROLE" \
    '{body: $b, visibility: {type: "role", value: $r}}')"
  resp="$(jira_curl -X POST -H 'Content-Type: application/json' -H 'Accept: application/json' \
    --data-binary "$payload" -w $'\n%{http_code}' "$JIRA_URL/rest/api/2/issue/$key/comment")"
  code="${resp##*$'\n'}"; cbody="${resp%$'\n'*}"
  if [ "$code" = "201" ]; then
    echo "Comment added ($SEC_ROLE only): $file"
    return 0
  fi
  echo "Comment failed for $file (HTTP $code):" >&2
  printf '%s' "$cbody" | jq . >&2 2>/dev/null || printf '%s\n' "$cbody" >&2
  return 1
}

# Read back the security level and every comment's visibility.
verify_security() {
  local key="$1" json lvl open bad=0
  json="$(jira_curl -H 'Accept: application/json' \
    "$JIRA_URL/rest/api/2/issue/$key?fields=security,comment")"
  lvl="$(printf '%s' "$json" | jq -r '.fields.security.name // "NONE"')"
  if [ "$lvl" = "$SEC_LEVEL_NAME" ]; then
    echo "Verified: security level $lvl"
  else
    echo "VERIFY FAILED: $key is at level '$lvl', not '$SEC_LEVEL_NAME'. It is public." >&2
    bad=1
  fi
  open="$(printf '%s' "$json" | jq -r --arg r "$SEC_ROLE" \
    '[.fields.comment.comments[]? | select((.visibility.value // "") != $r)] | length')"
  if [ "$open" = "0" ]; then
    echo "Verified: every comment restricted to $SEC_ROLE"
  else
    echo "VERIFY FAILED: $open comment(s) on $key are not restricted to $SEC_ROLE." >&2
    bad=1
  fi
  return $bad
}

# name-array of strings -> JSON [{"name": ...}]
arr_named() {
  local -n _a="$1"
  if [ "${#_a[@]}" -eq 0 ]; then echo '[]'; return; fi
  printf '%s\n' "${_a[@]}" | jq -R '{name: .}' | jq -s '.'
}

# name-array of strings -> JSON ["...", "..."]
arr_plain() {
  local -n _a="$1"
  if [ "${#_a[@]}" -eq 0 ]; then echo '[]'; return; fi
  printf '%s\n' "${_a[@]}" | jq -R '.' | jq -s '.'
}

# name-array -> JSON [{"add":{"name":...}}]  (Jira "update" verb; additive, preserves existing)
arr_addname() {
  local -n _a="$1"
  if [ "${#_a[@]}" -eq 0 ]; then echo '[]'; return; fi
  printf '%s\n' "${_a[@]}" | jq -R '{add:{name:.}}' | jq -s '.'
}

# str-array -> JSON [{"add":...}]  (labels-type custom field; additive)
arr_addstr() {
  local -n _a="$1"
  if [ "${#_a[@]}" -eq 0 ]; then echo '[]'; return; fi
  printf '%s\n' "${_a[@]}" | jq -R '{add:.}' | jq -s '.'
}

# name-array -> JSON [{"remove":{"name":...}}]  (Jira "update" verb)
arr_delname() {
  local -n _a="$1"
  if [ "${#_a[@]}" -eq 0 ]; then echo '[]'; return; fi
  printf '%s\n' "${_a[@]}" | jq -R '{remove:{name:.}}' | jq -s '.'
}

# str-array -> JSON [{"remove":...}]  (labels-type custom field)
arr_delstr() {
  local -n _a="$1"
  if [ "${#_a[@]}" -eq 0 ]; then echo '[]'; return; fi
  printf '%s\n' "${_a[@]}" | jq -R '{remove:.}' | jq -s '.'
}

# Refuse an out-of-support version in Affects CS or Fix Version/s. The project
# renames a branch that reaches end of life to "<version>(EOL)", so that list is
# the source. Affects ES is left out: an ES branch keeps its own support dates,
# so ES 10.6 is current while CS 10.6 is not. A removal is exempt: a stale EOL
# value has to be able to come off. No token or no answer from the server skips
# the check rather than blocking the edit. A token Jira does not accept stops a
# real run, and a dry run says that it skipped the check.
reject_eol_versions() {
  local key="$1" resp code body v stripped rc=0
  local -a eol=() bad=()
  [ "${#AFFECTS[@]}" -gt 0 ] || [ "${#FIXINS[@]}" -gt 0 ] || return 0
  resp="$(jira_curl -H 'Accept: application/json' -w $'\n%{http_code}' "$JIRA_URL/rest/api/2/project/$key/versions" 2>/dev/null)" || return 0
  code="${resp##*$'\n'}"; body="${resp%$'\n'*}"
  if [ "$code" != "200" ]; then
    # A token Jira does not accept reads as anonymous, which sees no project
    whoami_check 2>/dev/null || rc=$?
    [ "$rc" = 1 ] || return 0
    [ "$DRY_RUN" = 1 ] || die "Jira did not accept the stored token, so the versions were not checked for end of life. Run ~/jira --login."
    echo "[dry-run] versions not checked for end of life: Jira did not accept the token." >&2
    return 0
  fi
  mapfile -t eol < <(printf '%s' "$body" | jq -r '.[].name | select(endswith("(EOL)")) | sub("\\(EOL\\)$";"")')
  [ "${#eol[@]}" -gt 0 ] || return 0
  for v in "${AFFECTS[@]}" "${FIXINS[@]}"; do
    stripped="${v%(EOL)}"
    if [ "$stripped" != "$v" ] || printf '%s\n' "${eol[@]}" | grep -qxF "$v"; then bad+=("$v"); fi
  done
  [ "${#bad[@]}" -eq 0 ] && return 0
  die "Out of support, so not valid for Affects or Fix: $(printf '%s\n' "${bad[@]}" | sort -u | tr '\n' ' ')
Out of support in $key: $(printf '%s\n' "${eol[@]}" | tr '\n' ' ')
To take a stale value off a ticket use --remove-affects-version or
--remove-fix-version."
}

# A search URL, as ~/tt prints it, is cut down to its jql= part and decoded.
# ORDER BY cannot sit inside the brackets the time limit adds, so it is dropped
dedup_jql() {
  local q="$1"
  if [[ "$q" == http* ]]; then
    q="${q#*jql=}"; q="${q%%&*}"
    q="$(printf '%b' "${q//%/\\x}")"
  fi
  printf '%s' "$q" | sed -E "s/[[:space:]]+ORDER[[:space:]]+BY[[:space:]][^\"']*\$//I"
}

# Run each duplicate search again, limited to tickets created since the searches
# were last read in full. Approval can come days after that read, and a ticket
# filed in between is one it could not see. The limit is in relative minutes, so
# time zones and clock skew between this machine and the server play no part.
# Returns 1 when any search finds a ticket
dedup_check() {
  local started mins q jql resp code body found=0
  started="$(date --iso-8601=seconds)"
  mins=$(( ($(date +%s) - DEDUP_SINCE_S) / 60 + 2 ))
  echo "=== Duplicate searches: tickets created since $DEDUP_SINCE ===" >&2
  for q in "${DEDUP_JQL[@]}"; do
    jql="$(dedup_jql "$q")"
    resp="$(jira_curl -G -H 'Accept: application/json' -w $'\n%{http_code}' \
      --data-urlencode "jql=($jql) AND created >= -${mins}m" \
      --data-urlencode 'fields=summary,status' --data-urlencode 'maxResults=50' \
      "$JIRA_URL/rest/api/2/search/jql")" || die "Duplicate search failed: $jql"
    code="${resp##*$'\n'}"; body="${resp%$'\n'*}"
    [ "$code" = "200" ] || die "Duplicate search failed (HTTP $code): $jql
$(printf '%s' "$body" | jq -r '.errorMessages[]?' 2>/dev/null)"
    echo "  $jql" >&2
    if [ "$(printf '%s' "$body" | jq -r '.issues | length')" = "0" ]; then
      echo "    none" >&2
    else
      found=1
      printf '%s' "$body" | jq -r '.issues[]? | "    \(.key) [\(.fields.status.name)] \(.fields.summary)"' >&2
    fi
  done
  echo "Searched at $started" >&2
  return $found
}

case "$MODE" in
  login)   require_auth; echo "Login OK: $WHOAMI"; exit 0 ;;
  whoami)  require_auth; echo "Authenticated as: $WHOAMI"; exit 0 ;;
  createmeta)
    require_auth
    jira_curl -H 'Accept: application/json' --get \
      --data-urlencode "projectKeys=$PROJECT" \
      --data-urlencode "issuetypeNames=$ISSUETYPE" \
      --data-urlencode "expand=projects.issuetypes.fields" \
      "$JIRA_URL/rest/api/2/issue/createmeta" \
      | jq -r --arg proj "$PROJECT" --arg itype "$ISSUETYPE" '
          (.projects // []) as $p
          | [$p[].issuetypes[]?] as $t
          | if ($p|length)==0 then "No project \($proj), or no create permission."
            elif ($t|length)==0 then "No issue type \($itype) in project \($proj)."
            else
              $t[].fields | to_entries[]
              | select(.value.required==true)
              | "required: \(.key)\t(\(.value.name))"
            end'
    exit 0 ;;
  comment)
    [ -n "$COMMENT_KEY" ] || die "--comment requires an issue key (e.g. MDEV-12345)"
    if [ -n "$DESC_FILE" ]; then
      [ -f "$DESC_FILE" ] || die "comment body file not found: $DESC_FILE"
      DESCRIPTION="$(< "$DESC_FILE")"
    fi
    [ -n "$DESCRIPTION" ] || die "comment body required (-d or --description-file)"
    check_body "The comment body" "$DESCRIPTION"
    DESCRIPTION="$(map_mentions "$(md_blocks_to_wiki "$DESCRIPTION")")"
    if [ -n "$COMMENT_ID" ]; then
      [[ "$COMMENT_ID" =~ ^[0-9]+$ ]] || die "--comment-id takes the comment number, as in focusedCommentId=NNN: $COMMENT_ID"
      require_auth
      curl_url="$JIRA_URL/rest/api/2/issue/$COMMENT_KEY/comment/$COMMENT_ID"
      link="$JIRA_URL/browse/$COMMENT_KEY?focusedCommentId=$COMMENT_ID"
      resp="$(jira_curl -H 'Accept: application/json' -w $'\n%{http_code}' "$curl_url")"
      code="${resp##*$'\n'}"; old="${resp%$'\n'*}"
      [ "$code" = "200" ] || die "Cannot read comment $COMMENT_ID on $COMMENT_KEY (HTTP $code)"
      [ "$(printf '%s' "$old" | jq --arg b "$DESCRIPTION" '.body == $b')" != "true" ] || die "Comment $COMMENT_ID already has this text, so there is nothing to change."
      # An edit keeps who can see the comment; only --dev-only narrows it
      vis="$(printf '%s' "$old" | jq -c '.visibility // null | if . then {type, value} else null end')"
      if [ "$DEV_ONLY" = 1 ]; then vis="$(jq -cn --arg r "$SEC_ROLE" '{type: "role", value: $r}')"; fi
      payload="$(jq -n --arg b "$DESCRIPTION" --argjson v "$vis" '{body: $b} + (if $v then {visibility: $v} else {} end)')"
      echo "=== Edit comment: $link  (as $WHOAMI) ===" >&2
      echo "=== Visible to: $(printf '%s' "$vis" | jq -r 'if . then "\(.type) \(.value)" else "everyone" end') ===" >&2
      echo "=== Change ===" >&2
      diff -u --label posted --label new <(printf '%s' "$old" | jq -r '.body') <(printf '%s\n' "$DESCRIPTION") >&2 || true
      if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] comment not changed." >&2; exit 0; fi
      if [ "$ASSUME_YES" != 1 ]; then
        echo "Confirm this change to comment $COMMENT_ID on $COMMENT_KEY. Press Enter 3x (Ctrl-C to abort)." >&2
        read -rp "1x... " _ < /dev/tty
        read -rp "2x... " _ < /dev/tty
        read -rp "3x... " _ < /dev/tty
      fi
      resp="$(jira_curl -X PUT -H 'Content-Type: application/json' -H 'Accept: application/json' \
        --data-binary "$payload" -w $'\n%{http_code}' "$curl_url")"
      code="${resp##*$'\n'}"; cbody="${resp%$'\n'*}"
      if [ "$code" != "200" ]; then
        echo "Comment edit failed (HTTP $code):" >&2
        printf '%s' "$cbody" | jq . >&2 2>/dev/null || printf '%s\n' "$cbody" >&2
        exit 1
      fi
      new="$(jira_curl -H 'Accept: application/json' "$curl_url")"
      [ "$(printf '%s' "$new" | jq --arg b "$DESCRIPTION" --argjson v "$vis" \
        '.body == $b and (.visibility // null | if . then {type, value} else null end) == $v')" = "true" ] \
        || die "Comment $COMMENT_ID on $COMMENT_KEY was changed, but the text or visibility read back is not what was sent. Check: $link"
      echo "Comment changed, and its text and visibility read back the same: $link"
      exit 0
    fi
    [ "$DRY_RUN" = 1 ] || require_auth
    if [ "$DEV_ONLY" = 1 ]; then
      payload="$(jq -n --arg b "$DESCRIPTION" --arg r "$SEC_ROLE" \
        '{body: $b, visibility: {type: "role", value: $r}}')"
    else
      payload="$(jq -n --arg b "$DESCRIPTION" '{body: $b}')"
    fi
    echo "=== Comment on: $JIRA_URL/browse/$COMMENT_KEY${WHOAMI:+  (as $WHOAMI)} ===" >&2
    if [ "$DEV_ONLY" = 1 ]; then echo "=== Visible to: role $SEC_ROLE ===" >&2; fi
    echo "=== Body ===" >&2
    printf '%s\n' "$DESCRIPTION" >&2
    if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] comment not posted." >&2; exit 0; fi
    if [ "$ASSUME_YES" != 1 ]; then
      echo "Confirm posting this comment to $COMMENT_KEY. Press Enter 3x (Ctrl-C to abort)." >&2
      read -rp "1x... " _ < /dev/tty
      read -rp "2x... " _ < /dev/tty
      read -rp "3x... " _ < /dev/tty
    fi
    resp="$(jira_curl -X POST -H 'Content-Type: application/json' -H 'Accept: application/json' \
      --data-binary "$payload" -w $'\n%{http_code}' "$JIRA_URL/rest/api/2/issue/$COMMENT_KEY/comment")"
    code="${resp##*$'\n'}"; cbody="${resp%$'\n'*}"
    if [ "$code" = "201" ]; then
      echo "Comment added to $COMMENT_KEY"
      id="$(printf '%s' "$cbody" | jq -r '.id // empty')"
      echo "URL: $JIRA_URL/browse/$COMMENT_KEY${id:+?focusedCommentId=$id}"
    else
      echo "Comment failed (HTTP $code):" >&2
      printf '%s' "$cbody" | jq . >&2 2>/dev/null || printf '%s\n' "$cbody" >&2
      exit 1
    fi
    exit 0 ;;
  worklog)
    [ -n "$WORKLOG_KEY" ] || die "--worklog requires an issue key (e.g. MDEV-12345)"
    [ -n "$TIME_SPENT" ] || die "--worklog needs --time-spent, e.g. --time-spent '1h 30m'"
    [[ "$TIME_SPENT" =~ ^[0-9]+[wdhm]([[:space:]]+[0-9]+[wdhm])*$ ]] \
      || die "--time-spent takes the Jira units w, d, h and m, as in '1h 30m': $TIME_SPENT"
    started="$(date -d "${STARTED:-now}" +%Y-%m-%dT%H:%M:%S.000%z 2>/dev/null)" \
      || die "--started is not a time: $STARTED"
    if [ -n "$DESC_FILE" ]; then
      [ -f "$DESC_FILE" ] || die "work log text file not found: $DESC_FILE"
      DESCRIPTION="$(< "$DESC_FILE")"
    fi
    [ -z "$DESCRIPTION" ] || check_body "The work log text" "$DESCRIPTION" 1
    payload="$(jq -n --arg t "$TIME_SPENT" --arg s "$started" --arg c "$DESCRIPTION" \
      '{timeSpent: $t, started: $s} + (if $c != "" then {comment: $c} else {} end)')"
    [ "$DRY_RUN" = 1 ] || require_auth
    echo "=== Work log on: $JIRA_URL/browse/$WORKLOG_KEY${WHOAMI:+  (as $WHOAMI)} ===" >&2
    printf '%s\n' "$payload" | jq . >&2
    if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] work log not added." >&2; exit 0; fi
    if [ "$ASSUME_YES" != 1 ]; then
      echo "Confirm adding this work log to $WORKLOG_KEY. Press Enter 3x (Ctrl-C to abort)." >&2
      read -rp "1x... " _ < /dev/tty
      read -rp "2x... " _ < /dev/tty
      read -rp "3x... " _ < /dev/tty
    fi
    resp="$(jira_curl -X POST -H 'Content-Type: application/json' -H 'Accept: application/json' \
      --data-binary "$payload" -w $'\n%{http_code}' "$JIRA_URL/rest/api/2/issue/$WORKLOG_KEY/worklog?adjustEstimate=leave")"
    code="${resp##*$'\n'}"; wbody="${resp%$'\n'*}"
    if [ "$code" = "201" ]; then
      echo "Work log added to $WORKLOG_KEY"
      id="$(printf '%s' "$wbody" | jq -r '.id // empty')"
      echo "URL: $JIRA_URL/browse/$WORKLOG_KEY${id:+?focusedWorklogId=$id}"
    else
      echo "Work log failed (HTTP $code):" >&2
      printf '%s' "$wbody" | jq . >&2 2>/dev/null || printf '%s\n' "$wbody" >&2
      exit 1
    fi
    exit 0 ;;
  link)
    [ -n "$LINK_KEY" ] || die "--link requires a source issue key (e.g. MDEV-12345)"
    [ "${#RELATES[@]}" -gt 0 ] || die "--link needs at least one --relates <KEY>"
    require_auth
    lt_resp="$(jira_curl -H 'Accept: application/json' -w $'\n%{http_code}' "$JIRA_URL/rest/api/2/issueLinkType")" \
      || die "Cannot reach $JIRA_URL to read the issue link types."
    lt_code="${lt_resp##*$'\n'}"; lt_json="${lt_resp%$'\n'*}"
    LT_NAMES="$(printf '%s' "$lt_json" | jq -r '.issueLinkTypes[]?.name' 2>/dev/null || true)"
    [ -n "$LT_NAMES" ] || die "Cannot read the issue link types from $JIRA_URL (HTTP $lt_code)."
    IN_DESC="$(printf '%s' "$lt_json" | jq -r --arg t "$LINK_TYPE" '.issueLinkTypes[]? | select(.name==$t) | .inward')"
    OUT_DESC="$(printf '%s' "$lt_json" | jq -r --arg t "$LINK_TYPE" '.issueLinkTypes[]? | select(.name==$t) | .outward')"
    if [ -z "$IN_DESC" ] || [ -z "$OUT_DESC" ]; then
      die "Unknown --link-type '$LINK_TYPE'. Valid: $(printf '%s' "$LT_NAMES" | paste -sd, - | sed 's/,/, /g')"
    fi
    if [ "$LINK_REVERSE" = 1 ]; then REL_DESC="$OUT_DESC"; else REL_DESC="$IN_DESC"; fi
    echo "=== Link on $JIRA_URL/browse/$LINK_KEY  (type: $LINK_TYPE, as $WHOAMI) ===" >&2
    for r in "${RELATES[@]}"; do echo "  $r $REL_DESC $LINK_KEY" >&2; done
    if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] links not created." >&2; exit 0; fi
    if [ "$ASSUME_YES" != 1 ]; then
      echo "Confirm creating these links. Press Enter 3x (Ctrl-C to abort)." >&2
      read -rp "1x... " _ < /dev/tty
      read -rp "2x... " _ < /dev/tty
      read -rp "3x... " _ < /dev/tty
    fi
    rc=0
    for r in "${RELATES[@]}"; do
      if [ "$LINK_REVERSE" = 1 ]; then
        payload="$(jq -n --arg t "$LINK_TYPE" --arg a "$r" --arg b "$LINK_KEY" '{type:{name:$t},inwardIssue:{key:$a},outwardIssue:{key:$b}}')"
      else
        payload="$(jq -n --arg t "$LINK_TYPE" --arg a "$LINK_KEY" --arg b "$r" '{type:{name:$t},inwardIssue:{key:$a},outwardIssue:{key:$b}}')"
      fi
      resp="$(jira_curl -X POST -H 'Content-Type: application/json' -H 'Accept: application/json' --data-binary "$payload" -w $'\n%{http_code}' "$JIRA_URL/rest/api/2/issueLink")"
      code="${resp##*$'\n'}"; lbody="${resp%$'\n'*}"
      if [ "$code" = "201" ]; then echo "Linked: $r $REL_DESC $LINK_KEY"
      else echo "Link failed ($LINK_KEY -> $r, HTTP $code):" >&2; printf '%s' "$lbody" | jq . >&2 2>/dev/null || printf '%s\n' "$lbody" >&2; rc=1; fi
    done
    exit $rc ;;
  edit)
    [ -n "$EDIT_KEY" ] || die "--edit requires an issue key (e.g. MDEV-12345)"
    if load_pat; then reject_eol_versions "${EDIT_KEY%%-*}"; fi
    av_json="$(jq -n --argjson a "$(arr_addname AFFECTS)" --argjson d "$(arr_delname AFFECTS_DEL)" '$a + $d')"
    fv_json="$(jq -n --argjson a "$(arr_addname FIXINS)"  --argjson d "$(arr_delname FIXINS_DEL)" '$a + $d')"
    ev_json="$(jq -n --argjson a "$(arr_addstr ESVERS)"   --argjson d "$(arr_delstr ESVERS_DEL)" '$a + $d')"
    lb_json="$(arr_addstr LABELS)"
    si_json="$(arr_addstr SUPPORT_IDS)"
    upd="$(jq -n --argjson av "$av_json" --argjson fv "$fv_json" --argjson ev "$ev_json" --argjson lb "$lb_json" --argjson si "$si_json" \
      '{}
       + (if ($av|length) > 0 then {versions: $av}            else {} end)
       + (if ($fv|length) > 0 then {fixVersions: $fv}         else {} end)
       + (if ($ev|length) > 0 then {customfield_10270: $ev}   else {} end)
       + (if ($lb|length) > 0 then {labels: $lb}              else {} end)
       + (if ($si|length) > 0 then {customfield_10279: $si}   else {} end)')"
    if [ -n "$ASSIGNEE" ]; then
      aid="$(resolve_assignee "$ASSIGNEE" "${EDIT_KEY%%-*}")"
      fld_json="$(jq -n --arg a "$aid" '{assignee:{accountId:$a}}')"
    else fld_json='{}'; fi
    if [ -n "$PRIORITY" ]; then fld_json="$(printf '%s' "$fld_json" | jq --arg p "$PRIORITY" '. + {priority: {name: $p}}')"; fi
    if [ -n "$SUMMARY" ]; then fld_json="$(printf '%s' "$fld_json" | jq --arg s "$SUMMARY" '. + {summary: $s}')"; fi
    if [ -n "$DESC_FILE" ]; then
      [ -f "$DESC_FILE" ] || die "description file not found: $DESC_FILE"
      DESCRIPTION="$(< "$DESC_FILE")"
      check_body "The description" "$DESCRIPTION"
      DESCRIPTION="$(map_mentions "$(md_blocks_to_wiki "$DESCRIPTION")")"
      fld_json="$(printf '%s' "$fld_json" | jq --arg d "$DESCRIPTION" '. + {description: $d}')"
    fi
    if [ "$SEC_BUG" = 1 ]; then fld_json="$(printf '%s' "$fld_json" | jq --arg id "$SEC_LEVEL_ID" '. + {security: {id: $id}}')"; fi
    [ "$(printf '%s' "$upd" | jq 'length')" -gt 0 ] || [ "$(printf '%s' "$fld_json" | jq 'length')" -gt 0 ] || die "--edit needs at least one --affects-version/--fix-version/--es-version/--label/--support-case-id/--assignee/--priority/--summary/--description-file/--security-bug, or the --remove- form of a version option"
    payload="$(jq -n --argjson u "$upd" --argjson f "$fld_json" \
      '(if ($u|length) > 0 then {update: $u} else {} end)
       + (if ($f|length) > 0 then {fields: $f} else {} end)')"
    echo "=== Edit : PUT $JIRA_URL/rest/api/2/issue/$EDIT_KEY ===" >&2
    echo "=== Update payload ===" >&2
    printf '%s\n' "$payload" | jq . >&2
    if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] update not applied." >&2; exit 0; fi
    require_auth
    echo "=== As : $WHOAMI ===" >&2
    if [ "$ASSUME_YES" != 1 ]; then
      echo "Confirm this change to $EDIT_KEY. Press Enter 3x (Ctrl-C to abort)." >&2
      read -rp "1x... " _ < /dev/tty
      read -rp "2x... " _ < /dev/tty
      read -rp "3x... " _ < /dev/tty
    fi
    resp="$(jira_curl -X PUT -H 'Content-Type: application/json' -H 'Accept: application/json' \
      --data-binary "$payload" -w $'\n%{http_code}' "$JIRA_URL/rest/api/2/issue/$EDIT_KEY")"
    code="${resp##*$'\n'}"; ebody="${resp%$'\n'*}"
    if [ "$code" = "204" ]; then
      echo "Updated: $EDIT_KEY"
      echo "URL: $JIRA_URL/browse/$EDIT_KEY"
      if [ "$SEC_BUG" = 1 ]; then verify_security "$EDIT_KEY" || exit 1; fi
    else
      echo "Edit failed (HTTP $code):" >&2
      printf '%s' "$ebody" | jq . >&2 2>/dev/null || printf '%s\n' "$ebody" >&2
      exit 1
    fi
    exit 0 ;;
  close)
    [ -n "$CLOSE_KEY" ] || die "--close requires an issue key (e.g. MDEV-12345)"
    [ -n "$RESOLUTION" ] || die "--close needs --resolution, e.g. --resolution Duplicate"
    require_auth
    # A ticket in Needs Feedback reaches Closed only through "No Feedback", which takes no
    # resolution. The step "Provide feedback" moves it to Open, then the steps are read again.
    # Jira gives that step name a trailing space
    for pass in 1 2; do
      tr_resp="$(jira_curl -H 'Accept: application/json' -w $'\n%{http_code}' \
        "$JIRA_URL/rest/api/2/issue/$CLOSE_KEY/transitions?expand=transitions.fields")" \
        || die "Cannot reach $JIRA_URL to read the steps of $CLOSE_KEY."
      tr_code="${tr_resp##*$'\n'}"; tr_json="${tr_resp%$'\n'*}"
      [ "$tr_code" = "200" ] || die "Cannot read the steps of $CLOSE_KEY (HTTP $tr_code)."
      TR_ID="$(printf '%s' "$tr_json" | jq -r '[.transitions[]? | select(.to.name=="Closed")][0].id // empty')"
      [ -n "$TR_ID" ] || die "$CLOSE_KEY has no step to Closed, it may be closed already. Steps: $(printf '%s' "$tr_json" | jq -r '[.transitions[]?.name] | join(", ")')"
      RES_NAMES="$(printf '%s' "$tr_json" | jq -r --arg id "$TR_ID" '.transitions[] | select(.id==$id) | .fields.resolution.allowedValues[]?.name')"
      [ -n "$RES_NAMES" ] && break
      FB_ID="$(printf '%s' "$tr_json" | jq -r '[.transitions[]? | select(.name | test("^\\s*Provide feedback\\s*$"))][0].id // empty')"
      [ "$pass" = 1 ] && [ -n "$FB_ID" ] \
        || die "$CLOSE_KEY: the step to Closed takes no resolution. Steps: $(printf '%s' "$tr_json" | jq -r '[.transitions[]?.name] | join(", ")')"
      # Check the resolution before the ticket changes, as the close step is read only after
      RES_ALL="$(jira_curl -H 'Accept: application/json' "$JIRA_URL/rest/api/2/resolution" | jq -r '.[]?.name')" \
        || die "Cannot read the resolutions from $JIRA_URL."
      grep -qxF -- "$RESOLUTION" <<< "$RES_ALL" \
        || die "Unknown --resolution '$RESOLUTION'. Valid: $(paste -sd, - <<< "$RES_ALL" | sed 's/,/, /g')"
      echo "=== $CLOSE_KEY is in Needs Feedback: the step Provide feedback moves it to Open first ===" >&2
      if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] issue not changed. The close step is read after Provide feedback." >&2; exit 0; fi
      if [ "$ASSUME_YES" != 1 ]; then
        echo "Confirm Provide feedback on $CLOSE_KEY, then closing it as $RESOLUTION. Press Enter 3x (Ctrl-C to abort)." >&2
        read -rp "1x... " _ < /dev/tty
        read -rp "2x... " _ < /dev/tty
        read -rp "3x... " _ < /dev/tty
        ASSUME_YES=1
      fi
      resp="$(jira_curl -X POST -H 'Content-Type: application/json' -H 'Accept: application/json' \
        --data-binary "$(jq -n --arg id "$FB_ID" '{transition:{id:$id}}')" -w $'\n%{http_code}' \
        "$JIRA_URL/rest/api/2/issue/$CLOSE_KEY/transitions")"
      [ "${resp##*$'\n'}" = "204" ] || die "Provide feedback on $CLOSE_KEY failed (HTTP ${resp##*$'\n'}): ${resp%$'\n'*}"
      echo "Provide feedback: $CLOSE_KEY is Open" >&2
    done
    grep -qxF -- "$RESOLUTION" <<< "$RES_NAMES" \
      || die "Unknown --resolution '$RESOLUTION'. Valid: $(paste -sd, - <<< "$RES_NAMES" | sed 's/,/, /g')"
    if [ "$RESOLUTION" = "Duplicate" ]; then
      [ "${#FIXINS[@]}" -gt 0 ] || FIXINS=("N/A")
      [ -n "$BUG_CATEGORY" ]    || BUG_CATEGORY="Not for Release Notes"
    fi
    if [ -n "$BUG_CATEGORY" ]; then
      CAT_NAMES="$(printf '%s' "$tr_json" | jq -r --arg id "$TR_ID" '.transitions[] | select(.id==$id) | .fields.customfield_10274.allowedValues[]?.value')"
      grep -qxF -- "$BUG_CATEGORY" <<< "$CAT_NAMES" \
        || die "Unknown --bug-category '$BUG_CATEGORY'. Valid: $(paste -sd, - <<< "$CAT_NAMES" | sed 's/,/, /g')"
    fi
    fv_json="$(jq -n '$ARGS.positional | map({name: .})' --args "${FIXINS[@]}")"
    payload="$(jq -n --arg id "$TR_ID" --arg r "$RESOLUTION" --arg c "$BUG_CATEGORY" --argjson fv "$fv_json" \
      '{transition:{id:$id},fields:({resolution:{name:$r}}
        + (if ($fv|length) > 0 then {fixVersions:$fv} else {} end)
        + (if $c != "" then {customfield_10274:{value:$c}} else {} end))}')"
    echo "=== Close $JIRA_URL/browse/$CLOSE_KEY  (resolution: $RESOLUTION, as $WHOAMI) ===" >&2
    [ "${#FIXINS[@]}" -eq 0 ] || echo "  Fix Version/s: $(IFS=,; echo "${FIXINS[*]}")" >&2
    [ -z "$BUG_CATEGORY" ]    || echo "  Bug Category: $BUG_CATEGORY" >&2
    if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] issue not closed." >&2; exit 0; fi
    if [ "$ASSUME_YES" != 1 ]; then
      echo "Confirm closing $CLOSE_KEY as $RESOLUTION. Press Enter 3x (Ctrl-C to abort)." >&2
      read -rp "1x... " _ < /dev/tty
      read -rp "2x... " _ < /dev/tty
      read -rp "3x... " _ < /dev/tty
    fi
    resp="$(jira_curl -X POST -H 'Content-Type: application/json' -H 'Accept: application/json' \
      --data-binary "$payload" -w $'\n%{http_code}' "$JIRA_URL/rest/api/2/issue/$CLOSE_KEY/transitions")"
    code="${resp##*$'\n'}"; tbody="${resp%$'\n'*}"
    if [ "$code" = "204" ]; then
      echo "Closed: $CLOSE_KEY (resolution: $RESOLUTION)"
      echo "URL: $JIRA_URL/browse/$CLOSE_KEY"
    else
      echo "Close failed (HTTP $code):" >&2
      printf '%s' "$tbody" | jq . >&2 2>/dev/null || printf '%s\n' "$tbody" >&2
      exit 1
    fi
    exit 0 ;;
esac

# --- create ---
[ -n "$SUMMARY" ] || die "--summary is required"
if [ "${#SEC_COMMENTS[@]}" -gt 0 ] && [ "$SEC_BUG" != 1 ]; then
  die "--sec-comment needs --security-bug"
fi
if [ "${#SEC_COMMENTS[@]}" -gt 0 ]; then
  for f in "${SEC_COMMENTS[@]}"; do
    [ -f "$f" ] || die "sec-comment file not found: $f"
    check_body "The comment in $f" "$(< "$f")"
    map_mentions "$(< "$f")" > /dev/null
  done
fi
if [ -n "$DESC_FILE" ]; then
  [ -f "$DESC_FILE" ] || die "description file not found: $DESC_FILE"
  DESCRIPTION="$(< "$DESC_FILE")"
fi
# A --security-bug with no body of its own falls back to the summary below, and
# a summary is one line by design, so the check runs before that fallback.
if [ -n "$DESCRIPTION" ]; then check_body "The description" "$DESCRIPTION"; DESCRIPTION="$(map_mentions "$(md_blocks_to_wiki "$DESCRIPTION")")"; fi
if [ -z "$DESCRIPTION" ] && [ "$SEC_BUG" = 1 ]; then DESCRIPTION="$SUMMARY"; fi
[ -n "$DESCRIPTION" ] || die "--description or --description-file is required"
[ "${#DEDUP_JQL[@]}" -gt 0 ] && [ -n "$DEDUP_SINCE" ] \
  || die "A new ticket needs --dedup-jql and --dedup-since: the duplicate searches run again right before the create (see --help)"
[[ "$DEDUP_SINCE" =~ (Z|UTC|GMT|[+-][0-9][0-9]:?[0-9][0-9])$ ]] \
  || die "--dedup-since needs its time zone, as date --iso-8601=seconds prints it: $DEDUP_SINCE"
DEDUP_SINCE_S="$(date -d "$DEDUP_SINCE" +%s 2>/dev/null)" || die "--dedup-since is not a time: $DEDUP_SINCE"
[ "$DEDUP_SINCE_S" -le "$(date +%s)" ] || die "--dedup-since is in the future: $DEDUP_SINCE"

if load_pat; then reject_eol_versions "$PROJECT"; fi
ASSIGNEE_ID=""
if [ -n "$ASSIGNEE" ]; then ASSIGNEE_ID="$(resolve_assignee "$ASSIGNEE" "$PROJECT")"; fi

versions_json="$(arr_named AFFECTS)"
fixins_json="$(arr_named FIXINS)"
components_json="$(arr_named COMPONENTS)"
labels_json="$(arr_plain LABELS)"
esvers_json="$(arr_plain ESVERS)"

fields="$(jq -n \
  --arg proj "$PROJECT" --arg type "$ISSUETYPE" \
  --arg summary "$SUMMARY" --arg desc "$DESCRIPTION" \
  --arg prio "$PRIORITY" --arg env "$ENVIRONMENT" --arg assignee "$ASSIGNEE_ID" \
  --argjson versions "$versions_json" \
  --argjson fixins "$fixins_json" \
  --argjson components "$components_json" \
  --argjson labels "$labels_json" \
  --argjson esvers "$esvers_json" \
  '{
     project: {key: $proj},
     issuetype: {name: $type},
     summary: $summary,
     description: $desc
   }
   + (if ($versions|length)   > 0 then {versions: $versions}       else {} end)
   + (if ($fixins|length)     > 0 then {fixVersions: $fixins}      else {} end)
   + (if ($components|length) > 0 then {components: $components}    else {} end)
   + (if ($labels|length)     > 0 then {labels: $labels}           else {} end)
   + (if ($esvers|length)     > 0 then {customfield_10270: $esvers}  else {} end)
   + (if $prio != "" then {priority: {name: $prio}} else {} end)
   + (if $assignee != "" then {assignee: {accountId: $assignee}} else {} end)
   + (if $env  != "" then {environment: $env}       else {} end)')"

if [ -n "$EXTRA_FILE" ]; then
  [ -f "$EXTRA_FILE" ] || die "json-extra file not found: $EXTRA_FILE"
  fields="$(jq -n --argjson a "$fields" --argjson b "$(cat "$EXTRA_FILE")" '$a + $b')"
fi

if [ "$SEC_BUG" = 1 ]; then
  fields="$(jq -n --argjson a "$fields" --arg id "$SEC_LEVEL_ID" '$a + {security: {id: $id}}')"
fi

payload="$(jq -n --argjson f "$fields" '{fields: $f}')"

echo "=== Target : POST $JIRA_URL/rest/api/2/issue ===" >&2
echo "=== Payload ===" >&2
printf '%s\n' "$payload" | jq . >&2

if [ "$DRY_RUN" = 1 ]; then
  echo "[dry-run] payload not posted." >&2
  if [ "${#SEC_COMMENTS[@]}" -gt 0 ]; then
    echo "[dry-run] would post as $SEC_ROLE-only comments, in order:" >&2
    printf '  %s\n' "${SEC_COMMENTS[@]}" >&2
  fi
  if load_pat && whoami_check; then
    dedup_check || echo "[dry-run] a ticket created since --dedup-since matches: the create would stop here." >&2
  else
    echo "[dry-run] duplicate searches not run: no stored token, or Jira did not accept it." >&2
  fi
  exit 0
fi

require_auth
echo "=== As : $WHOAMI ===" >&2

if [ "$ASSUME_YES" != 1 ]; then
  if [ "$SEC_BUG" = 1 ]; then
    echo "Confirm creation of this $SEC_LEVEL_NAME-only security ticket. Press Enter 3x (Ctrl-C to abort)." >&2
  else
    echo "Confirm creation of this PUBLIC ticket. Press Enter 3x (Ctrl-C to abort)." >&2
  fi
  read -rp "1x... " _ < /dev/tty
  read -rp "2x... " _ < /dev/tty
  read -rp "3x... " _ < /dev/tty
fi

dedup_check || die "Not created. A ticket created since --dedup-since matches a duplicate search. Read each one listed above."

resp="$(jira_curl -X POST \
  -H 'Content-Type: application/json' -H 'Accept: application/json' \
  --data-binary "$payload" -w $'\n%{http_code}' "$JIRA_URL/rest/api/2/issue")"
code="${resp##*$'\n'}"; body="${resp%$'\n'*}"

if [ "$code" = "201" ]; then
  key="$(printf '%s' "$body" | jq -r '.key')"
  echo "Created: $key"
  echo "URL: $JIRA_URL/browse/$key"
else
  echo "Create failed (HTTP $code):" >&2
  printf '%s' "$body" | jq . >&2 2>/dev/null || printf '%s\n' "$body" >&2
  exit 1
fi

if [ "$SEC_BUG" = 1 ]; then
  rc=0
  if [ "${#SEC_COMMENTS[@]}" -gt 0 ]; then
    for f in "${SEC_COMMENTS[@]}"; do
      post_dev_comment "$key" "$f" || rc=1
    done
  fi
  verify_security "$key" || rc=1
  [ "$rc" = 0 ] || die "$key needs attention: see the failures above."
fi
