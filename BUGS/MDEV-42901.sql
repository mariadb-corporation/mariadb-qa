# Requires debug_sync, log_bin and two connections: run TRUNCATE TABLE in the second one; at its first wait, run SET DEBUG_SYNC='now SIGNAL go' in the first one; kill the server at the second wait, restart it, then run the last two statements; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1), (2), (3);
SELECT @@gtid_binlog_pos;
SET DEBUG_SYNC='ib_open_after_dict_open SIGNAL hit WAIT_FOR go EXECUTE 2';
TRUNCATE TABLE t1;
SELECT COUNT(*) FROM t1;
SELECT @@gtid_binlog_pos;
#CLI: COUNT(*) is 0, and @@gtid_binlog_pos is the same as before the TRUNCATE; expected: the TRUNCATE in the binary log, or the 3 rows
#ERR: - (no error)
