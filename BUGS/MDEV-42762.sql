# Requires /tmp/t1.txt with 4294967296 zero bytes and one byte 'b': truncate -s 4294967296 /tmp/t1.txt; printf b >> /tmp/t1.txt
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/t1.txt' INTO TABLE t1 CHARACTER SET binary (@b) SET a=1;
SELECT LENGTH(@b) AS len, HEX(RIGHT(@b, 1)) AS last_byte;
#CLI: 4294965175, 00, with no warning (optimized build; a debug build asserts); expected 4294967297, 62, or an error
#ERR: - (no error)

# Requires /tmp/t1.txt with 4294967296 zero bytes and one byte 'b': truncate -s 4294967296 /tmp/t1.txt; printf b >> /tmp/t1.txt
CREATE TABLE t1 (a LONGTEXT CHARACTER SET utf8mb4);
LOAD DATA INFILE '/tmp/t1.txt' INTO TABLE t1 CHARACTER SET utf8mb4 (a);
SELECT COUNT(*) FROM t1;
#CLI: Query OK, 0 rows affected for LOAD DATA, then 0, with no warning (optimized build; a debug build asserts); expected an error
#ERR: - (no error)
