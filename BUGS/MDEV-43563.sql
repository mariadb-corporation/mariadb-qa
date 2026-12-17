INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1);
SELECT VERSION(), CURRENT_USER() FROM t1;
SELECT VERSION(), CURRENT_USER();
#CLI: v2.0.1 duckdb, then 12.3.4-MariaDB-log root@localhost; expected the second line for both
#ERR: - (no error)
