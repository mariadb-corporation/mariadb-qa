CREATE TABLE t1 (a BIT(8));
INSERT INTO t1 VALUES (0),(5);
CREATE TABLE t2 (b TIME, KEY (b));
INSERT INTO t2 VALUES ('00:00:00'),('00:00:05');
SELECT COUNT(*) FROM t1 JOIN t2 ON t1.a = t2.b;
SELECT COUNT(*) FROM t1 JOIN t2 IGNORE INDEX (b) ON t1.a = t2.b;
#CLI: 1 with the index and 2 with IGNORE INDEX (b); expected the same count both ways (2: 0 with 00:00:00, 5 with 00:00:05)
#ERR: - (no error)
