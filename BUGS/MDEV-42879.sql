# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb --binlog_format=ROW
SET GLOBAL slave_connections_needed_for_purge= 0;
CREATE TABLE t1 (a INT PRIMARY KEY, b LONGTEXT) ENGINE=InnoDB;
BEGIN;
INSERT INTO t1 VALUES (1, REPEAT('a', 20000)), (2, REPEAT('a', 20000)), (3, REPEAT('a', 20000)), (4, REPEAT('a', 20000)), (1, 'x');
INSERT INTO t1 VALUES (5, REPEAT('b', 40000));
COMMIT;
FLUSH BINARY LOGS;
PURGE BINARY LOGS TO 'binlog-000001.ibb';
#CLI: ERROR 1378 (HY000): A purgeable log is in use, will not purge, on the PURGE BINARY LOGS
#ERR: - (no error)
