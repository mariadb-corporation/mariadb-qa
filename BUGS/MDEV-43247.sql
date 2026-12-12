# Requires the mariadb-dump and mariadb-import steps of the # Shell lines; ref bug report for MTR testcase
CREATE DATABASE db1;
USE db1;
CREATE SEQUENCE s1 START WITH 100 CACHE 1;
CREATE TABLE t1 (a INT DEFAULT NEXTVAL(s1), b INT) ENGINE=InnoDB;
INSERT INTO t1 (b) VALUES (1),(2);
# Shell: mkdir dump1; mariadb-dump --dir=dump1 db1 > dump1.out
DROP DATABASE db1;
# Shell: mariadb-import --dir=dump1
SELECT TABLE_NAME, TABLE_TYPE FROM information_schema.TABLES WHERE TABLE_SCHEMA='db1' ORDER BY 1;
#CLI: mariadb-import: Error: 4091, Unknown SEQUENCE: 's1', when using script: <dir>/db1/t1.sql, statement count = 12; the SELECT gives no rows; expected s1 and t1
#ERR: - (no error)
