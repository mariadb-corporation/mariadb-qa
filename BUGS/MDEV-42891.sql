# Requires MTR, Galera with wsrep_gtid_mode=1, log_bin and log_slave_updates on two nodes; the last INSERT runs from a second connection of the same node; ref bug report for MTR testcase
SET GLOBAL gtid_strict_mode=1;
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
SET SESSION binlog_alter_two_phase=1;
ALTER TABLE t1 ADD COLUMN b INT;
INSERT INTO t1 VALUES (1,1);
INSERT INTO t1 VALUES (2,2);
#CLI: optimized builds: ERROR 1950 on the first INSERT, the second INSERT never returns, and the other node commits both
#ERR: optimized builds: [ERROR] mariadbd: Error writing file 'master-bin' (errno: 1950 "Unknown error 1950")
#ERR: debug builds, on the first INSERT: Assertion `state() == s_executing || state() == s_preparing || state() == s_prepared || state() == s_must_abort || state() == s_aborting || state() == s_cert_failed || state() == s_must_replay' failed
