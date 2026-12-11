INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b LONGBLOB) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, 'abcdef');
SELECT RIGHT(b, 2) FROM t1;
#CLI: ERROR 1296 (HY000): Got error 122 'Binder Error: No function matches the given name and argument types 'right(BLOB, INTEGER_LITERAL)'. You might need to add explicit type casts. Candidate functions: right(VARCHAR, BIGINT) -> VARCHAR ' from DuckDB; expected ef
#ERR: - (no error)

INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, c VARBINARY(20)) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, 'abcdef');
SELECT a FROM t1 WHERE c LIKE 'abc%';
#CLI: ERROR 1296 (HY000): Got error 122 'Binder Error: No function matches the given name and argument types '~~(BLOB, STRING_LITERAL)'. You might need to add explicit type casts. Candidate functions: ~~(VARCHAR, VARCHAR) -> BOOLEAN LINE' from DuckDB; expected 1
#ERR: - (no error)
