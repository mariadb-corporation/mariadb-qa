CREATE TABLE t1 (a BIGINT, KEY(a));
INSERT INTO t1 VALUES (1),(2),(3);
CREATE TABLE t2 (b INT);
INSERT INTO t2 VALUES (1);
DELETE t1 FROM t1, t2 WHERE t1.a = 1.5e0;
SELECT * FROM t1;
#CLI: rows 1 and 3; expected 1, 2 and 3
#ERR: - (no error)

CREATE TABLE t1 (a BIGINT, KEY(a));
INSERT INTO t1 VALUES (1),(2),(3);
CREATE TABLE t2 (b DOUBLE);
INSERT INTO t2 VALUES (1.5),(2);
SELECT * FROM t2 WHERE b NOT IN (SELECT a FROM t1);
#CLI: returns no rows; expected 1 row (1.5)
#ERR: - (no error)

CREATE TABLE t1 (a DATETIME, KEY(a));
INSERT INTO t1 VALUES ('2020-01-01 10:00:00'),('2020-01-01 10:00:01');
SELECT a FROM t1 WHERE a = '2020-01-01 10:00:00.6';
#CLI: 2020-01-01 10:00:00; expected no row
#ERR: - (no error)

CREATE TABLE t1 (a TINYINT, d DECIMAL(10,2), KEY (a), KEY (d));
INSERT INTO t1 VALUES (1, 1.01), (2, 2.00);
SELECT COUNT(*) FROM t1 WHERE a = 0.6e0;
SELECT COUNT(*) FROM t1 WHERE d = 1.005;
#CLI: 1 and 1; expected 0 and 0 (as with IGNORE INDEX (a, d))
#ERR: - (no error)

CREATE TABLE t1 (a INT, KEY (a));
INSERT INTO t1 VALUES (1),(2);
SELECT a FROM t1 WHERE a = '1.5';
#CLI: 2; expected no row
#ERR: - (no error)
