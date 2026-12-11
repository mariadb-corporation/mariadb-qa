# Requires two sessions: the first BEGIN and UPDATE run in session 1, the second BEGIN up to its COMMIT in session 2, then the next COMMIT in session 1; ref bug report for MTR testcase
INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, 0);
CREATE TABLE t2 (a INT PRIMARY KEY) ENGINE=InnoDB;
BEGIN;
UPDATE t1 SET b = 1 WHERE a = 1;
BEGIN;
INSERT INTO t1 VALUES (2, 2);
INSERT INTO t2 VALUES (2);
UPDATE t1 SET b = 2 WHERE a = 1;
COMMIT;
COMMIT;
SELECT COUNT(*) FROM t1 WHERE a = 2;
SELECT COUNT(*) FROM t2 WHERE a = 2;
#CLI: the second UPDATE gives ERROR 1296 (HY000): Got error 168 'TransactionContext Error: Conflict on update!' from DuckDB; then 0 and 1; expected 0 and 0, or 1 and 1
#ERR: - (no error)
