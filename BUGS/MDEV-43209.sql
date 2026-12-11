# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb on the primary and on the replica (MASTER_USE_GTID=slave_pos); create t1 while the replica runs, then STOP SLAVE and SET GLOBAL rpl_semi_sync_slave_enabled= ON on the replica; run the two INSERTs from two connections, the second once the first waits for the replica, then START SLAVE on the replica; ref bug report for MTR testcase
# Replication setup required
CREATE TABLE t1 (a INT) ENGINE=InnoDB;
SET GLOBAL rpl_semi_sync_master_enabled= ON;
SET SESSION gtid_seq_no= 100;
INSERT INTO t1 VALUES (1);
SET SESSION gtid_seq_no= 100;
INSERT INTO t1 SELECT seq FROM seq_1_to_100000;
SHOW STATUS LIKE 'Rpl_semi_sync_master_no_tx';
#CLI: after START SLAVE, the second INSERT returns at once, the first one only after rpl_semi_sync_master_timeout (10 seconds); Rpl_semi_sync_master_no_tx is 1, Rpl_semi_sync_master_get_ack is 2, and Rpl_semi_sync_master_status is OFF
#ERR: [Warning] Timeout waiting for reply of binlog (file: binlog-000000.ibb, pos:17803), last semi-sync at file binlog-000000.ibb, position 518748 GTID 0-1-100.
#ERR: [Note] Semi-sync replication switched OFF.
#ERR: debug builds, at the second INSERT: int Repl_semi_sync_master::write_tranx_in_binlog(THD *, const Repl_semi_sync_trx_info *): Assertion `m_active_tranxs->compare(inf, &m_commit_inf)' failed.
