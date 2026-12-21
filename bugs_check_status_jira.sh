#!/bin/bash

echo 'Use of this script is reserved to MariaDB employees!'
echo 'Press enter 3x to confirm you are an authorized MariaDB employee...'
read -p '1x...'
read -p '2x...'
read -p '3x...'

# Note that lines starting with '#' are not filtered, as regularly bug filters are disabled to avoid missing other bugs
# Instead, only 'fixed' (and empty lines) in the known bugs list are filtered, as the former are bugs which are truly fixed
# This may sometimes also scan a bug number which is mentioned in a ##### header, but his is quite fine and can be informative
# The script also checks the web version for both 'Fixed' and 'Duplicate' resolutions, though the latter may sometimes mean
# that the duplicated/original/main bug was not fixed yet. Do *not* mark those as '## Fixed' please

# Jira is read with the email and API token that ~/jira --login stores
API='https://mariadb.atlassian.net/rest/api/2'
TOKEN="${JIRA_PAT:-$(cat ${HOME}/.config/mariadb-qa/jira.pat 2>/dev/null)}"
EMAIL="${JIRA_EMAIL:-$(cat ${HOME}/.config/mariadb-qa/jira.email 2>/dev/null)}"
jira() { curl -sS -K <(printf 'user = "%s:%s"\n' "${EMAIL//[[:space:]]/}" "${TOKEN//[[:space:]]/}") "$@"; }
# Jira answers a token it does not accept as an anonymous user, who sees no ticket
if [ "$(jira -o /dev/null -w '%{http_code}' "${API}/myself")" != "200" ]; then
  echo "Jira did not accept the email and API token. Check them with ~/jira --whoami"
  exit 1
fi

KEYS="$(grep --binary-files=text -svEi '^[ \t]*$|fixed|no parsable frames' ${HOME}/mariadb-qa/known_bugs.strings ${HOME}/mariadb-qa/known_bugs.strings.SAN ${HOME}/mariadb-qa/known_bugs.strings.sec ${HOME}/mariadb-qa/known_bugs.strings.SAN.sec ${HOME}/mariadb-qa/REGEX_ERRORS_FILTER.info ${HOME}/mariadb-qa/UBSAN.filter ${HOME}/mariadb-qa/ASAN.filter ${HOME}/mariadb-qa/filter.sql.info | grep --binary-files=text -Eo 'MDEV-[0-9]+|MENT-[0-9]+' | sort -u)"
echo "${KEYS}" | wc -l | sed 's|^|Scanning |;s|$| bugs...|'
echo "Only bugs which are fixed will be listed below, so they can be updated (add leading '# ' and '## Fixed' before MDEV number) in ${HOME}/mariadb-qa/known_bugs.strings and/or ${HOME}/mariadb-qa/known_bugs.strings.SAN and/or ${HOME}/mariadb-qa/REGEX_ERRORS_FILTER.info:"
# One search for all of them, read page by page. Jira leaves out a number it does not know
LIST="$(echo "${KEYS}" | paste -sd,)"
PAGE=""
while :; do
  BODY="$(jq -n --arg j "key in (${LIST}) AND resolution in (Fixed, Duplicate) ORDER BY key" --arg p "${PAGE}" '{jql: $j, fields: ["resolution"], maxResults: 1000} + (if $p != "" then {nextPageToken: $p} else {} end)')"
  RESP="$(jira -H 'Content-Type: application/json' -X POST --data "${BODY}" "${API}/search/jql")"
  if ! echo "${RESP}" | jq -r '.issues[] | .key + ": " + .fields.resolution.name' 2>/dev/null; then
    echo "Jira did not answer the search: ${RESP:0:300}"
    exit 1
  fi
  PAGE="$(echo "${RESP}" | jq -r '.nextPageToken // empty')"
  [ -n "${PAGE}" ] || break
done
