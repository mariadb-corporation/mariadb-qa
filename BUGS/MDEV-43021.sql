# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb --binlog_format=ROW --max_binlog_size=64K
CREATE TABLE t1 (a INT AUTO_INCREMENT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
FLUSH BINARY LOGS;
SET @k= 100;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
SET @k= 15847;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
SET @k= 16168;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
SET @k= 16156;
INSERT INTO t1 (b) VALUES (REPEAT('x', @k));
INSERT INTO t1 (b) VALUES (REPEAT('z', 32700));
