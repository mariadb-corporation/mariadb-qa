# Requires the mariadb-dump and mariadb-import steps of the # Shell lines; ref bug report for MTR testcase
CREATE DATABASE db1;
CREATE TABLE db1.t1 (a INT PRIMARY KEY, id INT NOT NULL AUTO_INCREMENT, KEY k1 (id)) ENGINE=InnoDB;
CREATE TABLE db1.t2 (a INT);
INSERT INTO db1.t1 (a) VALUES (1),(2);
INSERT INTO db1.t2 VALUES (1);
# Shell: mkdir dump1; mariadb-dump --dir=dump1 db1
DROP DATABASE db1;
# Shell: mariadb-import --dir=dump1
SELECT COUNT(*) FROM db1.t1;
SELECT COUNT(*) FROM db1.t2;
#CLI: Error: 1075, Incorrect table definition; there can be only one auto column and it must be defined as a key, when using statement: ALTER TABLE `t1` DROP INDEX `k1`; the SELECTs give 0 and 0; expected 2 and 1
#ERR: - (no error)
