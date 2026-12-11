# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb on the primary and on the replica (MASTER_USE_GTID=slave_pos); run the SQL on the primary, wait until the replica has the row, then STOP SLAVE, SET GLOBAL rpl_semi_sync_slave_enabled= ON and START SLAVE on the replica; ref bug report for MTR testcase
# Replication setup required
CREATE TABLE t1 (a INT) ENGINE=InnoDB;
SET GLOBAL rpl_semi_sync_master_timeout= 500;
SET GLOBAL rpl_semi_sync_master_enabled= ON;
INSERT INTO t1 VALUES (1);
SHOW STATUS LIKE 'Rpl_semi_sync_master_status';
#CLI: Rpl_semi_sync_master_status is OFF after the INSERT, and ON after the replica starts as a semi-sync replica; the primary has server_id 1, the replica server_id 2
#ERR: [Note] Semi-sync replication switched ON with slave (server_id: 1) at (, 0) GTID 0-1-6
#ERR: [Note] Start semi-sync binlog_dump to slave (server_id: 2), GTID 0-1-6
