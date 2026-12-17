# Requires m/s replication setup with a CS 10.11 or 11.4 replica, binlog_format=STATEMENT, and the mariadb-dump of a CS 13.x build in the # Shell line; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=MyISAM;
INSERT INTO t1 SELECT 1 FROM DUAL WHERE SLEEP(3) >= 0;
# Shell, on the replica while its SQL thread runs the INSERT: mariadb-dump --dump-slave=1 test t1 > d.sql
#CLI: d.sql has MASTER_LOG_POS=827 and the row of t1, while the replica is at Exec_Master_Log_Pos 1062; expected MASTER_LOG_POS=1062
#ERR: - (no error)
