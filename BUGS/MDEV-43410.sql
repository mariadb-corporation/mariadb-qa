# Requires a second connection; ref bug report for MTR testcase. The second connection runs the second START TRANSACTION, the two UPDATEs and the first COMMIT
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1, 0), (2, 0);
SET TRANSACTION READ ONLY;
START TRANSACTION;
SELECT * FROM t1 WHERE a = 1 LOCK IN SHARE MODE;
START TRANSACTION;
UPDATE t1 SET b= 1 WHERE a = 2;
UPDATE t1 SET b= 1 WHERE a = 1;
SELECT * FROM t1 WHERE a = 2 LOCK IN SHARE MODE;
COMMIT;
START TRANSACTION;
INSERT INTO t1 VALUES (3, 0);
COMMIT;
#CLI: the second SELECT ... LOCK IN SHARE MODE gives ERROR 1213 (40001): Deadlock found when trying to get lock; try restarting transaction; the INSERT of the next transaction then gives ERROR 1792 (25006): Cannot execute statement in a READ ONLY transaction; expected the INSERT to work
#ERR: - (no error)

CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1, 0), (2, 0);
SET TRANSACTION READ ONLY;
SET autocommit= 0;
SELECT * FROM t1;
SET autocommit= 1;
START TRANSACTION;
INSERT INTO t1 VALUES (4, 0);
COMMIT;
#CLI: ERROR 1792 (25006): Cannot execute statement in a READ ONLY transaction; expected the INSERT to work
#ERR: - (no error)
