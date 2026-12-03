# Requires /tmp/t1.txt with 2147483648 bytes 'a' and one byte 'b': perl -e 'print "a" x 1048576 for 1..2048; print "b"' > /tmp/t1.txt
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/t1.txt' INTO TABLE t1 CHARACTER SET binary (@b) SET a=1;
SET @n= CONCAT_WS('',@b,@b) IS NULL;
SELECT @n AS n;
DROP TABLE t1;
#CLI: 0; expected 1 (optimized build; a debug build asserts)
#ERR: - (no error)

# mysqld options required for replay: --max_allowed_packet=1073741824
SET @y= REPEAT('y', 67108864);
SET @l= LENGTH(EXPORT_SET(-1, @y, '', ',', 64));
SELECT @l AS l;
#CLI: 4227858495; expected NULL, with warning 1301 (optimized build; a debug build asserts)
#ERR: - (no error)

# Requires /tmp/t1.txt as in the first testcase
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/t1.txt' INTO TABLE t1 CHARACTER SET binary (@b) SET a=1;
SELECT HEX(@b) IS NULL AS n;
DROP TABLE t1;
#CLI: 0; expected 1, with warning 1301
#ERR: - (no error)

# Requires /tmp/t1.txt as in the first testcase
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/t1.txt' INTO TABLE t1 CHARACTER SET utf8mb4 (@b) SET a=1;
SELECT LENGTH(LOWER(@b COLLATE utf8mb4_unicode_520_ci)) AS l;
DROP TABLE t1;
#CLI: 2; expected 2147483649
#ERR: - (no error)

SET collation_connection= utf32_general_ci;
SELECT SPACE(1073741825) IS NULL AS n;
#CLI: 0; expected 1, with warning 1301
#ERR: - (no error)

# mysqld options required for replay: --max_allowed_packet=1073741824
CREATE TABLE t1 (a VARCHAR(10)) CHARACTER SET utf8mb4;
INSERT INTO t1 VALUES ('abc'), ('abd');
SELECT COUNT(DISTINCT CAST(a AS CHAR(1073741824) CHARACTER SET utf8mb4)) AS c FROM t1;
DROP TABLE t1;
#CLI: 1; expected 2
#ERR: - (no error)
