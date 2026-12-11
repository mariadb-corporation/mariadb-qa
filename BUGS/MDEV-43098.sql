INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, 6), (2, 6);
CREATE TABLE t2 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
INSERT INTO t2 VALUES (1, 7), (2, 8);
SELECT COUNT(*) FROM t1 JOIN t2 ON t1.a = t2.a WHERE t2.b = (SELECT MAX(b) + 1 FROM t1);
#CLI: no result, the SELECT does not end, and KILL does not end it; expected 1
#ERR: - (no error)
