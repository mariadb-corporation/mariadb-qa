INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b VARCHAR(40)) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, '{"a":1,"b":2}');
SELECT JSON_KEYS(b) FROM t1;
#CLI: [a, b]; expected ["a", "b"]
#ERR: - (no error)
