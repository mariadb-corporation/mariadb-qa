INSTALL SONAME 'ha_duckdb';
SET NAMES utf8mb4;
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1);
CREATE TABLE t2 (a INT PRIMARY KEY, b VARCHAR(10) CHARACTER SET latin1) ENGINE=InnoDB;
INSERT INTO t2 VALUES (1, 'é');
CREATE TABLE t3 (a INT PRIMARY KEY, b VARCHAR(10) CHARACTER SET utf16) ENGINE=InnoDB;
INSERT INTO t3 VALUES (1, 'B');
SELECT CHAR_LENGTH(t2.b) FROM t1 JOIN t2 ON t1.a = t2.a;
SELECT CHAR_LENGTH(t3.b) FROM t1 JOIN t3 ON t1.a = t3.a;
#CLI: ERROR 1296 (HY000): Got error 122 'Invalid Input Error: _mdb_scan of `test`.`t2` failed: Got error 168 'Invalid unicode (byte sequence mismatch) detected in value construction' from DuckDB' from DuckDB; 2; expected 1, 1
#ERR: [ERROR] FIBER: execution error: Got error 168 'Invalid unicode (byte sequence mismatch) detected in value construction' from DuckDB
