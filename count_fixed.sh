grep -hs 'Fixed' known_bugs.strings.SAN known_bugs.strings known_bugs.strings.SAN.sec known_bugs.strings.sec | grep -oE 'MDEV-[0-9]+|MENT-[0-9]+' | sort -u | wc -l
