# Requires MTR, a debug build, replication with binlog_format=ROW and two connections: KILL QUERY the INSERT while it waits at wait_in_enable_indexes; ref bug report for MTR testcase
CREATE TABLE t1 (a INT, KEY(a)) ENGINE=MyISAM;
SET SESSION debug_dbug='+d,wait_in_enable_indexes';
INSERT INTO t1 SELECT seq FROM seq_1_to_1000;
SELECT COUNT(*) FROM t1;
#CLI: 0 rows on the master and 1000 on the slave; expected the same count on both
#ERR: - (no error)
