#!/bin/bash
set +H

if [ -z "${KNOWN_BUGS}" ]; then
  KNOWN_BUGS="${HOME}/mariadb-qa/known_bugs.strings"
fi
if [ ! -r "${KNOWN_BUGS}" ]; then
  echo "KNOWN_BUGS (${KNOWN_BUGS}) was not readable by this script"
  exit 1
fi

# Delete 0-byte files
find . -size 0 -type f -print0 | xargs -0 -I{} rm '{}'

# Delete known bugs. ${KNOWN_BUGS}.sec holds the dev-only security bugs; it is not in git and may be absent. Each line is one search string: -d '\n' stops xargs from reading quotes. -H names the file also when there is only one .string file
grep --binary-files=text -hvE '^[ \t]*$|^#' ${KNOWN_BUGS} ${KNOWN_BUGS}.sec 2>/dev/null | sed 's|[ \t]\+##.*$||' | xargs -d '\n' -I{} grep --binary-files=text -HFi "{}" ${PWD}/*.string 2>/dev/null | sed 's|.string:.*$|.*|' | xargs -I{} echo "rm {}" | xargs -I{} bash -c "{}"
