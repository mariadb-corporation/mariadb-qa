# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb --binlog_format=ROW; needs a second connection, ref bug report for MTR testcase (with a replica). The second connection runs the BEGIN and the INSERT ... SELECT, and the COMMIT at the end
CREATE TABLE t1 (a INT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1, 'a');
BEGIN;
INSERT INTO t1 SELECT seq + 100, REPEAT('y', 1000) FROM seq_1_to_200;
SELECT @@gtid_binlog_state;
RESET MASTER;
SELECT @@gtid_binlog_state;
INSERT INTO t1 VALUES (2, 'b');
SELECT @@gtid_binlog_state;
COMMIT;
#CLI: RESET MASTER gives ERROR 4244 (HY000): Cannot execute RESET MASTER as the binlog is in use by an active transaction; @@gtid_binlog_state is then empty, and the next two commits get GTIDs that SHOW BINLOG EVENTS already has (0-100-1 and 0-100-2 with server_id 100)
#ERR: - (no error on the primary); a replica that connects again stops with: Slave SQL: Could not execute Write_rows_v1 event on table test.t1; Duplicate entry '2' for key 'PRIMARY', Error_code: 1062
