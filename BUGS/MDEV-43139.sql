INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, -1), (2, 1);
SELECT BIT_COUNT(b) FROM t1 WHERE a = 1;
SELECT b << 40 FROM t1 WHERE a = 2;
#CLI: 32, ERROR 1296 (HY000): Got error 122 'Out of Range Error: Left-shift value 40 is out of range' from DuckDB; expected 64, 1099511627776
#ERR: - (no error)
