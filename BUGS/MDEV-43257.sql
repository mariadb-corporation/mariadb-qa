# Requires the mariadb-dump and mariadb-import steps of the # Shell lines; ref bug report for MTR testcase
CREATE DATABASE db1;
CREATE TABLE db1.t1 (a INT, CONSTRAINT c1 CHECK (a > 0)) ENGINE=MyISAM;
INSERT INTO db1.t1 VALUES (1);
# Shell: mkdir dump1; mariadb-dump --dir=dump1 db1
DROP DATABASE db1;
# Shell: mariadb-import --dir=dump1
SHOW CREATE TABLE db1.t1;
INSERT INTO db1.t1 VALUES (-5);
SELECT a FROM db1.t1 ORDER BY a;
#CLI: SHOW CREATE TABLE has no CONSTRAINT `c1`; the INSERT of -5 succeeds, and the SELECT gives -5 and 1; expected ERROR 4025 (23000): CONSTRAINT `c1` failed for `db1`.`t1`
#ERR: - (no error)
