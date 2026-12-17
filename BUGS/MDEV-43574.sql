# Requires a second connection; ref bug report for MTR testcase. The second connection runs the first SET, the BEGIN and the first SELECT
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1,1),(2,2);
SET SESSION innodb_table_lock_on_full_scan= ON;
BEGIN;
SELECT * FROM t1 FOR UPDATE;
SET SESSION innodb_lock_wait_timeout= 1;
SELECT * FROM t1 FOR UPDATE SKIP LOCKED;
#CLI: ERROR 1205 (HY000): Lock wait timeout exceeded; try restarting transaction, after innodb_lock_wait_timeout; expected an empty set at once
#ERR: - (no error)
