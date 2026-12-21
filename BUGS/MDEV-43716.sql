INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (id INT PRIMARY KEY, a INT, b DOUBLE DEFAULT (RAND())) ENGINE=DuckDB;
CREATE TABLE t2 (id INT PRIMARY KEY, a INT, b INT DEFAULT (a + 1)) ENGINE=DuckDB;
#CLI: ERROR 1296 (HY000): Got error 168 'Catalog Error: Scalar Function with name rand does not exist! ...' from DuckDB, and ERROR 1296 (HY000): Got error 168 'Binder Error: DEFAULT value cannot contain column names' from DuckDB; expected no error
#ERR: - (no error)
