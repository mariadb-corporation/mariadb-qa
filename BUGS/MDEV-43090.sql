# Requires m/s setup; on the replica: STOP SLAVE SQL_THREAD before the INSERT, then START SLAVE SQL_THREAD, then STOP SLAVE SQL_THREAD while the SQL thread is in the state 'Buffering Partial_rows_log_event'
SET GLOBAL binlog_row_event_fragment_threshold= 1024;
CREATE TABLE t1 (a INT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1, REPEAT('a', 8388608));
