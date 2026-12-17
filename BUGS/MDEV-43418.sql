CREATE TABLE t1 (i INT, v INT AS (HEX(i) = 'a') VIRTUAL, KEY(v)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
INSERT INTO t1 (i) VALUES (10),(11);
ALTER TABLE t1 COLLATE utf8mb4_bin;
SELECT i, v FROM t1 FORCE INDEX(v) WHERE v=1;
SELECT i, v FROM t1 IGNORE INDEX(v) WHERE v=1;
CHECK TABLE t1 EXTENDED;
#CLI: FORCE INDEX gives 10 0, IGNORE INDEX gives no row; CHECK TABLE: Warning InnoDB: Index 'v' contains 1 entries, should be 2. and error Corrupt; expected no row for both, and status OK
#ERR: [ERROR] InnoDB: Flagged corruption of `v` in table `test`.`t1` in CHECK TABLE; Wrong count

CREATE TABLE t1 (e ENUM('a','b') CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci, v VARCHAR(10) AS (HEX(e)) VIRTUAL, s VARCHAR(10) AS (HEX(e)) STORED, KEY(v)) ENGINE=InnoDB;
INSERT INTO t1 (e) VALUES ('a'),('b');
ALTER TABLE t1 MODIFY e ENUM('A','b') CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
SELECT e, v, s FROM t1;
SELECT e FROM t1 FORCE INDEX(v) WHERE v='41';
SELECT e FROM t1 IGNORE INDEX(v) WHERE v='41';
CHECK TABLE t1 EXTENDED;
#CLI: s gives 61 for A, FORCE INDEX gives no row, IGNORE INDEX gives A; CHECK TABLE: Warning InnoDB: Index 'v' contains 1 entries, should be 2. and error Corrupt; expected s 41, A for both, and status OK
#ERR: [ERROR] InnoDB: Flagged corruption of `v` in table `test`.`t1` in CHECK TABLE; Wrong count

CREATE TABLE t1 (a INT UNSIGNED, f FLOAT(10,2), v VARCHAR(30) AS (CONCAT(a, ' ', f)) VIRTUAL, s VARCHAR(30) AS (CONCAT(a, ' ', f)) STORED, KEY(v)) ENGINE=InnoDB;
INSERT INTO t1 (a, f) VALUES (7, 1.5);
ALTER TABLE t1 MODIFY a INT(5) UNSIGNED ZEROFILL, MODIFY f FLOAT(10,4);
SELECT a, f, v, s FROM t1;
CHECK TABLE t1 EXTENDED;
#CLI: s gives 7 1.50, v gives 00007 1.5000; CHECK TABLE: Warning InnoDB: Index 'v' contains 0 entries, should be 1. and error Corrupt; expected s 00007 1.5000, and status OK
#ERR: [ERROR] InnoDB: Flagged corruption of `v` in table `test`.`t1` in CHECK TABLE; Wrong count
