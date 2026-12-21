# Requires the mariadb-dump step of the # Shell line; ref bug report for MTR testcase
CREATE TABLE t1 (a INT, b VARCHAR(10));
INSERT INTO t1 VALUES (1, '');
# Shell: mariadb-dump --xml test t1 > /tmp/t1.xml
CREATE TABLE t2 LIKE t1;
LOAD XML INFILE '/tmp/t1.xml' INTO TABLE t2;
SELECT b IS NULL FROM t2;
#CLI: 1; expected 0
#ERR: - (no error)
