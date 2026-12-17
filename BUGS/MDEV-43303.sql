INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b DECIMAL(10,2)) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, 10000000.00);
SELECT b * b FROM t1;
#CLI: ERROR 1296 (HY000): Got error 122 'Out of Range Error: Overflow in multiplication of DECIMAL(18) (1000000000 * 1000000000). You might want to add an explicit cast to a bigger decimal.' from DuckDB; expected 100000000000000.0000
#ERR: - (no error)
