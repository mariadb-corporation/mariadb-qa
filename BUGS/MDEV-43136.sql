# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb --innodb_binlog_state_interval=4294967296; then read the binary log by GTID: connect a replica with master_use_gtid=slave_pos, or run mariadb-binlog --read-from-remote-server --start-position=0-100-1 binlog-000000.ibb; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1);
