INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, e ENUM('z','y','x')) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, 'x');
SELECT a FROM t1 WHERE e = 3;
SELECT e + 0 FROM t1;
#CLI: ERROR 1296 (HY000): Got error 122 'Conversion Error: Could not convert string 'x' to INT32 when casting from source column e' from DuckDB, ERROR 1296 (HY000): Got error 122 'Binder Error: No function matches the given name and argument types '+(VARCHAR, INTEGER_LITERAL)'' from DuckDB; expected 1, 3
#ERR: - (no error)
