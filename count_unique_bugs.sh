#!/bin/bash

TOTAL="$(grep -hsoE 'MDEV-[0-9]+|MENT-[0-9]+' known_bugs.strings known_bugs.strings.sec | sort -u | wc -l)"
MENT="$(grep -hsoE 'MENT-[0-9]+' known_bugs.strings known_bugs.strings.sec | sort -u | wc -l)"
MDEV="$(grep -hsoE 'MDEV-[0-9]+' known_bugs.strings known_bugs.strings.sec | sort -u | wc -l)"

echo "MDEV: ${MDEV} + MENT: ${MENT} = TOTAL: ${TOTAL}"
