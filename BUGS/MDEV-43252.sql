INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b TIME) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, '-01:30:05');
SELECT HOUR(b), MINUTE(b), SECOND(b) FROM t1;
#CLI: -1, -30 and -5; expected 1, 30 and 5
#ERR: - (no error)
