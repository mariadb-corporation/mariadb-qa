# Requires a server started with --log-bin --binlog-storage-engine=innodb, and the mariadb-dump step of the # Shell line; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1);
# Shell: mariadb-dump --single-transaction --master-data=2 --gtid test t1 > d1.sql
DROP TABLE t1;
#CLI: mariadb-dump: Couldn't execute 'SELECT BINLOG_GTID_POS('binlog-000000.ibb', '16966')': BINLOG_GTID_POS() is not available when --binlog-storage-engine is enabled (4247)
#ERR: - (no error)
