# Two connections: run the UPDATE in a second connection while the first one keeps its transaction open; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY, b INT, c INT, KEY(b)) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1,1,1),(2,2,2),(3,3,3);
SET innodb_table_lock_on_full_scan=ON;
BEGIN;
SELECT * FROM t1 WHERE b<2 FOR UPDATE;
SET innodb_lock_wait_timeout=1;
UPDATE t1 SET c=0 WHERE a=3;
#CLI: ERROR 1205 (HY000): Lock wait timeout exceeded; try restarting transaction
#ERR: - (no error)
