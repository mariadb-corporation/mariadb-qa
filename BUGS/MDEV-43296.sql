INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b TINYINT, c INT) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, 100, 2000000000);
SELECT b + b FROM t1;
SELECT c + c FROM t1;
#CLI: ERROR 1296 (HY000): Got error 122 'Out of Range Error: Overflow in addition of INT8 (100 + 100)!' from DuckDB, and the same for INT32 (2000000000 + 2000000000); expected 200, 4000000000
#ERR: - (no error)
