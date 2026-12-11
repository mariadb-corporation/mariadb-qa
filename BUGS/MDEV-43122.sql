INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b VARCHAR(20)) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, '{"a":"x"}'), (2, '{"a":true}');
SELECT JSON_VALUE(b, '$.a') FROM t1 WHERE a = 1;
SELECT JSON_VALUE(b, '$.a') FROM t1 WHERE a = 2;
#CLI: "x", true; expected x, 1
#ERR: - (no error)
