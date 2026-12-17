CREATE TABLE t1 (c VARCHAR(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci, v INT AS (c='a') VIRTUAL, KEY(v)) ENGINE=InnoDB;
INSERT INTO t1 (c) VALUES ('A'),('a');
ALTER TABLE t1 MODIFY c VARCHAR(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
SELECT c, v FROM t1 FORCE INDEX(v) WHERE v=1;
SELECT c, v FROM t1 IGNORE INDEX(v) WHERE v=1;
CHECK TABLE t1 EXTENDED;
#CLI: FORCE INDEX gives A 0 and a 1, IGNORE INDEX gives a 1; CHECK TABLE: Warning InnoDB: Index 'v' contains 1 entries, should be 2. and error Corrupt; expected a 1 for both, and status OK
#ERR: [ERROR] InnoDB: Flagged corruption of `v` in table `test`.`t1` in CHECK TABLE; Wrong count

CREATE TABLE t1 (a INT, v INT AS (a+1) STORED) ENGINE=InnoDB;
INSERT INTO t1 (a) VALUES (3);
ALTER TABLE t1 DROP a, ADD a INT DEFAULT 10;
SELECT a, v FROM t1;
#CLI: 10 4; expected 10 11
#ERR: - (no error)

CREATE TABLE t1 (a INT, b INT, v INT AS (a+1) STORED) ENGINE=InnoDB;
INSERT INTO t1 (a, b) VALUES (3, 30);
ALTER TABLE t1 DROP a, CHANGE b a INT;
SELECT a, v FROM t1;
#CLI: 30 4; expected 30 31
#ERR: - (no error)

CREATE TABLE t1 (a INT, v1 INT AS (a+1) VIRTUAL, v2 INT AS (v1*10) VIRTUAL, s INT AS (v1*10) STORED, KEY(v2)) ENGINE=InnoDB;
INSERT INTO t1 (a) VALUES (1),(2);
ALTER TABLE t1 MODIFY v1 INT AS (a+2) VIRTUAL;
SELECT a, v1, v2, s FROM t1;
SELECT a, v2 FROM t1 FORCE INDEX(v2) WHERE v2=30;
CHECK TABLE t1 EXTENDED;
#CLI: s gives 20 and 30, FORCE INDEX(v2) gives a=2 v2=40, CHECK TABLE: Warning InnoDB: Index 'v2' contains 0 entries, should be 2. and error Corrupt; expected s 30 and 40, a=1 v2=30, and status OK
#ERR: [ERROR] InnoDB: Flagged corruption of `v2` in table `test`.`t1` in CHECK TABLE; Wrong count
