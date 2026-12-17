INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (id INT AUTO_INCREMENT PRIMARY KEY, a INT) ENGINE=DuckDB;
INSERT INTO t1 (a) VALUES (1);
ALTER TABLE t1 RENAME COLUMN a TO b;
#CLI: ERROR 1164 (42000): Storage engine DUCKDB doesn't support AUTO_INCREMENT columns; expected no error
#ERR: - (no error)
