# Requires MTR (multi_source suite, three servers); ref bug report for MTR testcase. Server 3 runs the first six lines (ports 3307 and 3308 are those of server 1 and 2), server 1 the three CREATE TABLE, server 3 the STOP SLAVE and the INSERT, a second connection to server 3 the BEGIN and the INSERT, server 1 the two gtid_seq_no pairs, server 3 the START SLAVE and then waits 10 seconds, the second connection the ROLLBACK, and server 2 the rest
SET GLOBAL gtid_ignore_duplicates=ON;
SET GLOBAL slave_parallel_threads=4;
SET GLOBAL innodb_lock_wait_timeout=1;
CHANGE MASTER 'a' TO master_host='127.0.0.1', master_port=3307, master_user='root', master_use_gtid=slave_pos;
CHANGE MASTER 'b' TO master_host='127.0.0.1', master_port=3308, master_user='root', master_use_gtid=slave_pos;
START ALL SLAVES;
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
CREATE TABLE t2 (a INT PRIMARY KEY) ENGINE=InnoDB;
CREATE TABLE t3 (a INT PRIMARY KEY) ENGINE=InnoDB;
STOP SLAVE 'a';
INSERT INTO t1 VALUES (1);
BEGIN;
INSERT INTO t2 VALUES (1);
SET SESSION gtid_seq_no=1000;
INSERT INTO t1 VALUES (1);
SET SESSION gtid_seq_no=1001;
INSERT INTO t2 VALUES (1);
START SLAVE 'a';
ROLLBACK;
SET SESSION sql_log_bin=0;
CREATE TABLE t3 (a INT PRIMARY KEY) ENGINE=InnoDB;
SET SESSION sql_log_bin=1;
SET SESSION gtid_seq_no=3000;
INSERT INTO t3 VALUES (1);
#CLI: optimized builds: on server 3, t3 stays empty, connection 'b' waits in "Waiting for other master connection to process the same GTID", and STOP SLAVE 'b' does not return
#ERR: debug builds: mariadbd: sql/rpl_parallel.cc:235: void finish_event_group(rpl_parallel_thread *, uint64, rpl_parallel_entry *, rpl_group_info *): Assertion `rgi->gtid_ignore_duplicate_state != rpl_group_info::GTID_DUPLICATE_OWNER' failed.
