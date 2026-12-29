# mysqld options required for replay:  --log_bin
SET binlog_format=ROW;
SET GLOBAL binlog_large_commit_threshold=10485760;
CREATE TABLE t (c LONGTEXT);
SET gtid_seq_no=1;
SET GLOBAL gtid_strict_mode=1;
INSERT INTO t VALUES (REPEAT('a',10485760));
SHOW MASTER STATUS;
#CLI: ERROR 1950 (HY000) at line 7: An attempt was made to binlog GTID 0-100-1 which would create an out-of-order sequence number with existing GTID 0-100-2, and gtid strict mode is enabled; SHOW MASTER STATUS is then empty
#ERR: [ERROR] Could not use master-bin for logging (error 1950). Turning logging off for the whole duration of the MariaDB server process. To turn it on again: fix the cause, shutdown the MariaDB server and restart it.
