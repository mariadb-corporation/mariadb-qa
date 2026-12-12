INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b DATE) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, '2001-02-05');
SET lc_time_names= 'de_DE';
SELECT DAYNAME(b), MONTHNAME(b) FROM t1;
#CLI: Monday and February; expected Montag and Februar
#ERR: - (no error)
