CREATE TABLE t0 (c1 TINYTEXT);
INSERT INTO t0 (c1) VALUES ('1'),('2'),('X');
SELECT c1 AS ca1 FROM t0  WHERE c1+c1 <= ANY (SELECT c1 AS ca2 FROM t0);
SELECT SUM(count) FROM (SELECT (c1 + c1 <= ANY (SELECT c1 AS ca2 FROM t0)) IS TRUE AS count FROM t0 ) AS ta_norec;
#CLI: the first SELECT gives X only; expected 1 and X, as the second SELECT counts 2. Each SELECT gives 3 warnings 1292 for 'X'
#ERR: - (no error)

CREATE TABLE t4 (c4 BIGINT UNSIGNED);
INSERT t4 () VALUES (12);
INSERT t4 () VALUES (9223372036854775808);
SELECT * FROM t4 WHERE (95 < ALL (SELECT c4 FROM t4));
SELECT SUM(count) FROM (SELECT ((95 < ALL (SELECT c4 FROM t4))) IS TRUE AS count FROM t4 ) AS ta_norec;
#CLI: the first SELECT gives both rows, 12 and 9223372036854775808; expected none, as the second SELECT counts 0
#ERR: - (no error)

CREATE TABLE t1 (c BIGINT UNSIGNED);
INSERT INTO t1 VALUES (0), (18446744073709551615);
SELECT COUNT(*) FROM t1 WHERE c >= ALL (SELECT c FROM t1);
#CLI: 2; expected 1 (only 18446744073709551615 is >= both values)
#ERR: - (no error)

CREATE TABLE t1 (a VARCHAR(10) COLLATE utf8mb4_bin);
INSERT INTO t1 VALUES ('Z');
CREATE TABLE t2 (b VARCHAR(10) CHARACTER SET latin1);
INSERT INTO t2 VALUES ('a'), ('Z');
SELECT COUNT(*) FROM t1 WHERE a >= ALL (SELECT b FROM t2);
#CLI: 1; expected 0 ('Z' < 'a' in utf8mb4_bin)
#ERR: - (no error)

CREATE TABLE t1 (x INT);
INSERT INTO t1 VALUES (1),(9),(10),(20);
CREATE TABLE t2 (c VARCHAR(10));
INSERT INTO t2 VALUES ('10'),('9');
SELECT x FROM t1 WHERE x < ANY (SELECT c FROM t2);
SELECT x FROM t1 WHERE x > ALL (SELECT c FROM t2);
#CLI: x < ANY gives 1; expected 1 and 9. x > ALL gives 10 and 20; expected 20
#ERR: - (no error)

CREATE TABLE t1 (a BIGINT);
INSERT INTO t1 VALUES (20010615),(374813590);
CREATE TABLE t2 (d DATE);
INSERT INTO t2 VALUES ('1970-01-01');
SELECT COUNT(*) FROM t2 WHERE d < ANY (SELECT a FROM t1);
SELECT COUNT(*) FROM t2 WHERE d > ALL (SELECT a FROM t1);
#CLI: d < ANY gives 0; expected 1 (1970-01-01 < 2001-06-15). d > ALL gives 1; expected 0
#ERR: - (no error)
