# Requires MTR, a debug build, binlog_format=MIXED or STATEMENT and two connections: KILL QUERY the INSERT while it waits at wait_in_enable_indexes; ref bug report for MTR testcase
CREATE TABLE t1 (a INT, KEY(a)) ENGINE=MyISAM;
SET SESSION debug_dbug='+d,wait_in_enable_indexes';
INSERT INTO t1 SELECT seq FROM seq_1_to_1000;
#CLI: ERROR 1034 (HY000): Repair killed by user with cause: 1; the binary log has the INSERT twice, with the error codes 1034 and 1317; expected once
#ERR: - (no error)
