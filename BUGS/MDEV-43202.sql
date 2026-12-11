INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b BIT(8)) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, b'11');
SELECT HEX(b) FROM t1;
SELECT a FROM t1 WHERE b = 3;
#CLI: 03, ERROR 1296 (HY000): Got error 122 'Conversion Error: Unimplemented type for cast (INTEGER -> BLOB)' from DuckDB; expected 3, 1
#ERR: - (no error)
