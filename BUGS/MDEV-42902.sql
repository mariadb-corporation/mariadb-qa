# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb --binlog_format=ROW --max_binlog_size=64K
SET GLOBAL slave_connections_needed_for_purge= 0;
CREATE TABLE t1 (a INT AUTO_INCREMENT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
FLUSH BINARY LOGS;
SET @k= 100;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
SET @k= 15847;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
SET @k= 16168;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
BEGIN;
INSERT INTO t1 (b) VALUES (REPEAT('y', 20000)), (REPEAT('z', 20000));
COMMIT;
FLUSH BINARY LOGS;
FLUSH BINARY LOGS;
PURGE BINARY LOGS TO 'binlog-000003.ibb';

# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb --binlog_format=ROW --max_binlog_size=64K
SET GLOBAL slave_connections_needed_for_purge= 0;
CREATE TABLE t1 (a INT AUTO_INCREMENT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
FLUSH BINARY LOGS;
SET @k= 16159;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
SET @k= 16168;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
XA START 'x1';
INSERT INTO t1 (b) VALUES ('a');
XA END 'x1';
XA PREPARE 'x1';
XA COMMIT 'x1';
FLUSH BINARY LOGS;
FLUSH BINARY LOGS;
PURGE BINARY LOGS TO 'binlog-000003.ibb';
