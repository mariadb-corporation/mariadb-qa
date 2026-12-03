# Run the CREATE and INSERT on MySQL 5.7, SET GLOBAL innodb_fast_shutdown=0, stop it, start the server on the same datadir, then run the SELECT; ref bug report for an MTR testcase that needs no MySQL
CREATE TABLE t1 (a INT) ENGINE=InnoDB PARTITION BY RANGE (a) SUBPARTITION BY HASH (a) SUBPARTITIONS 2 (PARTITION p0 VALUES LESS THAN MAXVALUE);
INSERT INTO t1 VALUES (1),(2);
SELECT * FROM t1;
