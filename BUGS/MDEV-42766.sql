# Requires mariadb-dump --tab and mariadb-import; ref bug report for MTR testcase
CREATE TABLE t1 (a INT, b INT INVISIBLE DEFAULT 7, c VARCHAR(10)) ENGINE=MyISAM;
INSERT INTO t1 (a,b,c) VALUES (1,2,'x');
# Shell: mariadb-dump --tab=<dir> test t1
DROP TABLE t1;
# Shell: mariadb test < <dir>/t1.sql; mariadb-import test <dir>/t1.txt
SELECT a, b, c FROM t1;
#CLI: 1 7 2; expected 1 2 x
#ERR: - (no error)
