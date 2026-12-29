# Requires MTR to reproduce
--source include/have_binlog_format_row.inc
--source include/master-slave.inc
--connection slave
--source include/stop_slave.inc
SET GLOBAL slave_parallel_threads=1;
--source include/start_slave.inc
--connection master
CREATE TABLE t (c TEXT);
--sync_slave_with_master
SET GLOBAL read_binlog_speed_limit=1;
--connection master
INSERT INTO t VALUES (REPEAT('a',5000));
--connection slave
--let $wait_condition= SELECT COUNT(*)=1 FROM information_schema.processlist WHERE state='Queueing master event to the relay log'
--source include/wait_condition.inc
STOP SLAVE IO_THREAD;
START SLAVE IO_THREAD;
--connection master
--sync_slave_with_master
--source include/stop_slave.inc
SET GLOBAL slave_parallel_threads=0, read_binlog_speed_limit=0;
--source include/start_slave.inc
--connection master
DROP TABLE t;
--source include/rpl_end.inc
