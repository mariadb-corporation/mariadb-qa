# Requires MTR & two connections: LOCK TABLES mysql.column_stats READ in the second, KILL QUERY of the DROP TABLE while it waits; ref bug report for MTR testcase
CREATE TABLE t1 (a INT);
INSERT INTO t1 SELECT seq FROM seq_1_to_100;
ANALYZE TABLE t1 PERSISTENT FOR ALL;
LOCK TABLES mysql.column_stats READ;
DROP TABLE t1;
UNLOCK TABLES;
CREATE TABLE t1 (a INT);
INSERT INTO t1 SELECT seq + 1000 FROM seq_1_to_100;
EXPLAIN EXTENDED SELECT * FROM t1 WHERE a > 500;
SELECT COUNT(*) FROM mysql.column_stats WHERE db_name='test' AND table_name='t1';
#CLI: EXPLAIN filtered 1.00 and 1 row of t1 in mysql.column_stats; expected filtered 100.00 and 0 rows
#ERR: - (no error)
