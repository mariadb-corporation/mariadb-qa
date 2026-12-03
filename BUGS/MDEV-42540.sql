# Requires a debug build started with --debug-sync-timeout=300, and two sessions: each ALTER TABLE waits at its DEBUG_SYNC point; run the lines from each 'now WAIT_FOR downgraded' to 'now SIGNAL goon' in the second session; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB PARTITION BY HASH (a) PARTITIONS 2;
INSERT INTO t1 VALUES (1, 1), (2, 2);
SET DEBUG_SYNC= 'alter_table_online_downgraded SIGNAL downgraded WAIT_FOR goon';
ALTER TABLE t1 FORCE, ALGORITHM=COPY, LOCK=NONE;
SET DEBUG_SYNC= 'now WAIT_FOR downgraded';
BEGIN;
INSERT INTO t1 VALUES (3, 3);
ROLLBACK;
BEGIN;
INSERT INTO t1 VALUES (4, 4);
SAVEPOINT s1;
INSERT INTO t1 VALUES (5, 5);
ROLLBACK TO SAVEPOINT s1;
COMMIT;
INSERT INTO t1 VALUES (6, 6), (1, 1);
SET DEBUG_SYNC= 'now SIGNAL goon';
SET DEBUG_SYNC= 'RESET';
SELECT * FROM t1 ORDER BY a;
SET DEBUG_SYNC= 'alter_table_online_downgraded SIGNAL downgraded WAIT_FOR goon';
ALTER TABLE t1 FORCE, ALGORITHM=COPY, LOCK=NONE;
SET DEBUG_SYNC= 'now WAIT_FOR downgraded';
BEGIN;
DELETE FROM t1 WHERE a = 1;
ROLLBACK;
UPDATE t1 SET b = 10 WHERE a = 1;
SET DEBUG_SYNC= 'now SIGNAL goon';
SET DEBUG_SYNC= 'RESET';
DROP TABLE t1;
#CLI: ERROR 1062 (23000): Duplicate entry '1' for key 'PRIMARY'
#CLI: SELECT gives 1 1 | 2 2 | 3 3 | 4 4 | 5 5 | 6 6; expected 1 1 | 2 2 | 4 4
#CLI: the second ALTER TABLE: ERROR 1032 (HY000): Can't find record in 't1'
#ERR: [ERROR] mariadbd: Can't find record in 't1'
