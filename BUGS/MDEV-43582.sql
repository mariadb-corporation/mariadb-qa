# Requires three connections; ref bug report for MTR testcase. The first connection runs the BEGIN, the first SELECT and the COMMIT, the second the OPTIMIZE TABLE, and the third the SET SESSION and the last SELECT
CREATE TABLE t1 (id INT PRIMARY KEY, b TEXT, FULLTEXT(b)) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1, 'apple banana'), (2, 'cherry');
SET GLOBAL innodb_optimize_fulltext_only= ON;
BEGIN;
SELECT COUNT(*) FROM t1;
OPTIMIZE TABLE t1;
SET SESSION lock_wait_timeout= 1;
SELECT COUNT(*) FROM t1;
COMMIT;
#CLI: OPTIMIZE TABLE has the state Waiting for table metadata lock until the COMMIT; the last SELECT gives ERROR 1205 (HY000): Lock wait timeout exceeded; try restarting transaction; expected: OPTIMIZE TABLE returns at once and the SELECT gives 2
#ERR: - (no error)
