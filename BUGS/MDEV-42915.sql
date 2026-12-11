# Replication setup required, primary with --binlog_storage_engine=innodb --binlog_format=ROW --max_binlog_size=64K; let the replica catch up before the last INSERT; the MTR testcase is in the bug report
CREATE TABLE t1 (a INT AUTO_INCREMENT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
FLUSH BINARY LOGS;
SET @k= 100;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
SET @k= 15848;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
SET @k= 16168;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
INSERT INTO t1 (b) VALUES ('a');
