INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b DATETIME) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, '2001-02-03 04:05:06');
SELECT CONVERT_TZ(b, '+00:00', '+03:00') FROM t1;
#CLI: ERROR 1296 (HY000): Got error 122 'Not implemented Error: Unknown TimeZone '+00:00'! Candidate time zones: "GMT0"' from DuckDB; expected 2001-02-03 07:05:06
#ERR: - (no error)

INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b TIME) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, '01:00:00');
SELECT ADDTIME(b, '-02:00:00'), SUBTIME(b, '02:00:00') FROM t1;
#CLI: 23:00:00, 23:00:00; expected -01:00:00, -01:00:00
#ERR: - (no error)

INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, b DATE) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, '2001-01-01');
SELECT WEEK(b), YEARWEEK(b) FROM t1;
#CLI: 1, 200101; expected 0, 200053
#ERR: - (no error)

INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1);
SELECT 0x41, X'42', b'1000011' FROM t1;
#CLI: 0, x, b; expected A, B, C
#ERR: - (no error)

INSTALL SONAME 'ha_duckdb';
SET time_zone='+00:00';
CREATE TABLE t1 (a INT PRIMARY KEY, b TIMESTAMP NULL) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, '2001-02-03 04:05:06');
SET time_zone='+03:00';
SELECT b FROM t1;
#CLI: 2001-02-03 04:05:06; expected 2001-02-03 07:05:06
#ERR: - (no error)

INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=DuckDB;
INSERT INTO t1 SELECT seq FROM seq_1_to_2000;
SET max_statement_time=2;
SELECT COUNT(*) FROM t1, t1 AS t2, t1 AS t3, t1 AS t4 WHERE t1.a + t2.a + t3.a + t4.a < 0;
#CLI: no result after 25 seconds; expected ERROR 1969 (70100) after 2 seconds
#ERR: - (no error)
