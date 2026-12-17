# Requires m/s setup; on the replica: STOP SLAVE SQL_THREAD before the INSERT, then START SLAVE SQL_THREAD, then STOP SLAVE SQL_THREAD while the SQL thread is in the state 'Buffering Partial_rows_log_event'
SET GLOBAL binlog_row_event_fragment_threshold= 1024;
CREATE TABLE t1 (a INT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1, REPEAT('a', 8388608));

# Requires m/s setup; on the replica: slave_parallel_threads=4, slave_parallel_mode=optimistic, and a transaction that holds SELECT b FROM t3 WHERE a = 1 FOR UPDATE until a worker is in the state 'Buffering Partial_rows_log_event'; on the primary: reconnect after the two SET GLOBAL lines
SET GLOBAL binlog_row_event_fragment_threshold= 1024;
SET GLOBAL max_allowed_packet= 67108864;
CREATE TABLE t1 (a INT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
CREATE TABLE t2 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
CREATE TABLE t3 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
INSERT INTO t2 VALUES (1, 0);
INSERT INTO t3 VALUES (1, 0);
BEGIN;
UPDATE t3 SET b= b + 1 WHERE a = 1;
UPDATE t2 SET b= b + 1 WHERE a = 1;
COMMIT;
BEGIN;
UPDATE t2 SET b= b + 10 WHERE a = 1;
INSERT INTO t1 VALUES (1, REPEAT('a', 33554432));
COMMIT;
#CLI: - (no error on the primary; the replica stops with Last_SQL_Errno 4253)
#ERR: [ERROR] Slave SQL: Broken Partial_rows_log_event stream. Found type Gtid, expected fragment 7670 / 33826, Gtid 0-1-7, Internal MariaDB error code: 4253
