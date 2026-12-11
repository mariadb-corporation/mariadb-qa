# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb --binlog_format=ROW
# the XA COMMIT runs in a second client, after the first client has ended
CREATE TABLE test.t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
SET SESSION sql_log_bin=0;
XA START 'x1';
INSERT INTO test.t1 VALUES (1);
XA END 'x1';
XA PREPARE 'x1';
XA COMMIT 'x1';
