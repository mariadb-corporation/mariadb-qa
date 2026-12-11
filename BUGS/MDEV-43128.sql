INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1), (2);
CREATE TABLE t2 (a INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t2 VALUES (1), (2);
LOCK TABLES t1 WRITE, t2 WRITE;
SELECT COUNT(*) FROM t1 JOIN t2 ON t1.a = t2.a;
#CLI: no result, the SELECT does not end, and KILL QUERY and KILL do not end it; expected 2
#ERR: - (no error)
