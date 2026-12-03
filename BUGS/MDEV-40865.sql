SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SELECT FIND_IN_SET('ắ', 'a');
#CLI: 0; expected 1
#ERR: - (no error)

SET NAMES utf8mb4 COLLATE utf8mb4_general_ci;
SELECT 'ắ' = 'a', FIND_IN_SET('ắ', 'a');
#CLI: 1, 0; expected 1, 1
#ERR: - (no error)

# Requires /tmp/t1.txt with 2147483648 bytes 'a', a comma and one byte 'b': perl -e 'print "a" x 1048576 for 1..2048; print ",b"' > /tmp/t1.txt
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/t1.txt' INTO TABLE t1 CHARACTER SET binary (@b) SET a=1;
SELECT FIND_IN_SET('b',@b);
#CLI: 0; expected 2
#ERR: - (no error)
