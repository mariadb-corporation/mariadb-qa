#!/bin/bash
# Ticket check for a PUBLIC repo (mariadb-qa): blocks a change that adds the number of a Jira
# ticket at a security level, such as a security bug, which only some people can see. It reads
# a unified diff and checks each ticket number on an added line or in the name of a new file.
# Git shows no lines for a binary file, so only the name of a new one is checked, as
# public_safety_scan.sh also skips binary files
#
# Usage:
#   git diff --cached -U0 --no-color --no-renames --no-ext-diff --no-textconv | restricted_ticket_scan.sh
#
# The Jira token comes from $JIRA_PAT or ~/.config/mariadb-qa/jira.pat, and the account email from
# $JIRA_EMAIL or ~/.config/mariadb-qa/jira.email, as for ~/jira. Without both the check cannot run:
# it says so, and lets the change through.
#
# Exit 0 = clean or not checked, 1 = a ticket at a security level, or Jira did not answer
set -uo pipefail

API='https://mariadb.atlassian.net/rest/api/2'
TOKEN="${JIRA_PAT:-$(cat "$HOME/.config/mariadb-qa/jira.pat" 2>/dev/null)}"
TOKEN="${TOKEN//[[:space:]]/}"
EMAIL="${JIRA_EMAIL:-$(cat "$HOME/.config/mariadb-qa/jira.email" 2>/dev/null)}"
EMAIL="${EMAIL//[[:space:]]/}"
DIFF="$(mktemp)" || exit 1
trap 'rm -f "$DIFF"' EXIT
cat > "$DIFF"

# What the change adds, one item a line: the file, then "+" and an added line, or "new" and the
# name of a new file
added() {
  LC_ALL=C awk '
    /^diff --git / { head = 1; line = substr($0, 12); path = substr(line, (length(line) - 1) / 2 + 2); sub(/^[a-z]\//, "", path); next }
    head && /^new file mode/ { print path "\tnew\t" path; next }
    /^@@/ { head = 0; next }
    !head && /^\+/ { print path "\t+\t" substr($0, 2) }
  ' "$DIFF"
}

# A call to the Jira REST interface with the token: prints the answer, then the HTTP code. When
# Jira does not answer, or answers with a temporary error (429 or 5xx), the call is tried again up
# to three times, after 1, 5 and 10 seconds
jira() {
  local resp wait
  for wait in 1 5 10 0; do
    resp="$(curl -sS --connect-timeout 10 --max-time 30 -K <(printf 'user = "%s:%s"\n' "$EMAIL" "$TOKEN") \
      -w $'\n%{http_code}' "$@")"
    case "${resp##*$'\n'}" in 000|429|5??) ;; *) break ;; esac
    [ "$wait" = 0 ] && break
    echo "restricted_ticket_scan: no answer from Jira, trying again in $wait s" >&2
    sleep "$wait"
  done
  printf '%s' "$resp"
}

fail() {
  echo "restricted_ticket_scan: $1, so the ticket numbers could not be checked"
  echo "$2, or (human, only if truly safe) override with --no-verify"
  exit 1
}

# Each ticket number once, in capitals as Jira keeps it
keys="$(added | cut -f3- | LC_ALL=C grep -aoE '[A-Za-z][A-Za-z0-9]+-[0-9]+' | tr '[:lower:]' '[:upper:]' | LC_ALL=C sort -u)"
if [ -z "$keys" ]; then echo "restricted_ticket_scan: clean"; exit 0; fi
if [ -z "$TOKEN" ] || [ -z "$EMAIL" ]; then
  echo "restricted_ticket_scan: no Jira token or email, so the ticket numbers were not checked (~/jira --login stores both)"
  exit 0
fi

# Jira answers a token it does not accept as an anonymous user, who sees no restricted ticket
resp="$(jira "$API/myself")"
[ "${resp##*$'\n'}" = "200" ] || fail "Jira did not accept the token (HTTP ${resp##*$'\n'})" "Check it with ~/jira --whoami"

# Only numbers that start with a Jira project are asked about, so words such as x86-64 are not
resp="$(jira "$API/project")"
projects="$(jq -r '.[].key' <<< "${resp%$'\n'*}" 2>/dev/null)"
[ "${resp##*$'\n'}" = "200" ] && [ -n "$projects" ] || fail "Jira did not list its projects (HTTP ${resp##*$'\n'})" "Try again"
keys="$(awk -F- 'NR == FNR { p[$0]; next } $1 in p' <(printf '%s\n' "$projects") <(printf '%s\n' "$keys"))"
if [ -z "$keys" ]; then echo "restricted_ticket_scan: clean"; exit 0; fi

# Ask Jira which of the numbers carry a security level, 5000 at a time, so most checks need
# one search. A search answers in pages, so each page is read
blocked=""
while mapfile -t -n 5000 chunk && [ "${#chunk[@]}" -gt 0 ]; do
  list="$(printf '"%s",' "${chunk[@]}")"
  page=""
  while :; do
    body="$(jq -n --arg j "key in (${list%,}) AND level is not EMPTY" --arg p "$page" \
      '{jql: $j, fields: ["security"], maxResults: 1000} + (if $p != "" then {nextPageToken: $p} else {} end)')"
    resp="$(jira -H 'Content-Type: application/json' -X POST --data "$body" "$API/search/jql")"
    found="$(jq -r '.issues[].key' <<< "${resp%$'\n'*}" 2>/dev/null)" && [ "${resp##*$'\n'}" = "200" ] \
      || fail "Jira did not answer the search (HTTP ${resp##*$'\n'})" "Try again"
    blocked+="$found"$'\n'
    page="$(jq -r '.nextPageToken // empty' <<< "${resp%$'\n'*}")"
    [ -n "$page" ] || break
  done
done <<< "$keys"

blocked="$(grep -v '^$' <<< "$blocked" | sort -u)"
if [ -z "$blocked" ]; then echo "restricted_ticket_scan: clean"; exit 0; fi
for k in $blocked; do
  echo "BLOCK (ticket):  $k is at a security level in Jira, so its number cannot go into this public repo"
  added | LC_ALL=C awk -F'\t' -v k="$k" '{ t = $0; sub(/^[^\t]*\t[^\t]*\t/, "", t) }
    toupper(t) ~ ("(^|[^A-Z0-9])" k "([^0-9]|$)") { print "    " $1 ": " ($2 == "new" ? "(new file)" : substr(t, 1, 200)) }' | sort -u
done
echo ""
echo "restricted_ticket_scan: a ticket only some people can see - NOT safe for the public repo."
echo "Remove the number, or (human, only if truly safe) override with --no-verify"
exit 1
