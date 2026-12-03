CREATE TABLE t1 (c SET('x','b','a')) PARTITION BY KEY (c) PARTITIONS 7;
INSERT INTO t1 VALUES (''),('x'),('x,b'),('a,b');
SELECT COUNT(*) FROM t1 WHERE c > 'b' AND c < 'x';
CREATE TABLE t2 (e ENUM('x','b','a'));
INSERT INTO t2 VALUES ('x'),('b'),('a'),('b');
ANALYZE TABLE t2 PERSISTENT FOR ALL;
SELECT COUNT(*) FROM t2 WHERE e > 'a' AND e < 'x';
#CLI: 0; expected 1
#CLI: 0; expected 2
#ERR: - (no error)

CREATE TABLE t1 (a INT, e ENUM('b','a','C'));
INSERT INTO t1 VALUES (1,'a'),(2,'b'),(3,'C');
ANALYZE TABLE t1 PERSISTENT FOR ALL;
SELECT COUNT(*) FROM t1 WHERE e BETWEEN 'a' AND 'b';
#CLI: 0; expected 2
#ERR: - (no error)

CREATE TABLE t1 (a INT, e ENUM('b','a','C'));
INSERT INTO t1 VALUES (1,'a'),(2,'b'),(3,'C');
ANALYZE TABLE t1 PERSISTENT FOR ALL;
SELECT COUNT(*) FROM t1 WHERE e >= 'a' AND e <= 'b';
#CLI: 0; expected 2
#ERR: - (no error)

CREATE TABLE t2 (a INT, s SET('b','a'));
INSERT INTO t2 VALUES (1,'a'),(2,'b');
ANALYZE TABLE t2 PERSISTENT FOR ALL;
SELECT COUNT(*) FROM t2 WHERE s BETWEEN 'a' AND 'b';
#CLI: 0; expected 2
#ERR: - (no error)
