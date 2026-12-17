INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b VARBINARY(10)) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, 'it''s');
SELECT CAST(b AS CHAR) FROM t1;
#CLI: it\x27s; expected it's
#ERR: - (no error)
