INSTALL SONAME 'ha_connect';
CREATE DATABASE db1;
CREATE TABLE db1.t1 (a INT NOT NULL, b INT) ENGINE=InnoDB;
CREATE TABLE db1.t2 (a INT NOT NULL, b INT) ENGINE=InnoDB;
INSERT INTO db1.t1 VALUES (1, 10);
INSERT INTO db1.t2 VALUES (1, 10);
CREATE TABLE t ENGINE=CONNECT TABLE_TYPE=MYSQL DBNAME='db1' TABNAME='t1';
CREATE TABLE t2 ENGINE=CONNECT TABLE_TYPE=MYSQL DBNAME='db1' TABNAME='t1';
UPDATE t SET b = 11 WHERE a = 1;
/* t2 */ UPDATE t2 SET b = 12 WHERE a = 1;
SELECT b FROM db1.t1;
SELECT b FROM db1.t2;
#CLI: ERROR 1296 (HY000): Got error 122 'Remote: You have an error in your SQL syntax; check the manual that corresponds to your MariaDB server version for the right syntax to use near 'UPDAt1E t SET b = 11 WHERE a = 1' at line 1' from CONNECT; then 10 and 12; expected no error, then 12 and 10
#ERR: - (no error)
