# Requires m/s replication setup, a debug build and binlog_format=ROW
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1);
SET SESSION debug_dbug='+d,simulate_file_write_error';
INSERT INTO t1 VALUES (2);
SET SESSION debug_dbug='';
INSERT INTO t1 VALUES (3);
SELECT * FROM t1;
#CLI: ERROR 3 (HY000): Error writing file './master-bin.000001' (Errcode: 28 "No space left on device") for the INSERT of 2; the master has the rows 1 and 3, the slave has the rows 1 and 2 and its SQL thread stops with ERROR 1062; expected the rows 1 and 3 on both
#ERR: [ERROR] mariadbd: Error writing file 'master-bin' (errno: 28 "No space left on device")
#ERR: [ERROR] Slave SQL: Could not execute Write_rows_v1 event on table test.t1; Duplicate entry '2' for key 'PRIMARY', Error_code: 1062; handler error HA_ERR_FOUND_DUPP_KEY; the event's master log master-bin.000001, end_log_pos 0, Gtid 0-1-4,
