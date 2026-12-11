# Requires debug_sync and two connections: run DROP TABLE in the second one, kill the server once it waits at the sync point, restart it, then run the last statement; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (100), PARTITION p1 VALUES LESS THAN MAXVALUE);
INSERT INTO t1 VALUES (1), (200);
SET DEBUG_SYNC='before_delete_table_stats SIGNAL hit WAIT_FOR go';
DROP TABLE t1;
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (100), PARTITION p1 VALUES LESS THAN MAXVALUE);
#CLI: ERROR 1050 (42S01): Table '`test`.`t1` /* Partition `p0` */' already exists
#ERR: [ERROR] DDL_LOG: Got error 1696 when trying to execute action for entry 3 of type 'drop table'
