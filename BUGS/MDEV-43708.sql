INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, 5);
SELECT CAST(b > 0 AS CHAR(10)) FROM t1;
SELECT COUNT(*) FROM t1 WHERE CONCAT(b > 0, '') = '1';
SELECT (b > 0) + 0 FROM t1;
#CLI: true, 0, ERROR 1296 (HY000): Got error 122 'Binder Error: No function matches the given name and argument types '+(BOOLEAN, INTEGER_LITERAL)'. ...' from DuckDB; expected 1, 1, 1
#ERR: - (no error)
