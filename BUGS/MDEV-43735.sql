# Requires MTR & Galera; ref bug report for MTR testcase
CREATE GLOBAL TEMPORARY TABLE t1 (a INT) ON COMMIT PRESERVE ROWS;
INSERT INTO t1 VALUES (1);
DROP TABLE t1;
CREATE TABLE t1 (a INT PRIMARY KEY);
INSERT INTO t1 VALUES (1),(2);
SELECT COUNT(*) FROM t1;
#CLI: node 2 gives 0, expected 2
#ERR: [ERROR] Slave SQL: Error 'Table 't1' already exists' on query. Default database: 'test'. Query: 'CREATE TABLE t1 (a INT PRIMARY KEY)', Internal MariaDB error code: 1050
#ERR: [Warning] WSREP: Ignoring error 'Table 't1' already exists' on query. Default database: 'test'. Query: 'CREATE TABLE t1 (a INT PRIMARY KEY)', Error_code: 1050
