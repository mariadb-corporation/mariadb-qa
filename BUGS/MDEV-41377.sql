CREATE TABLE t1 (a INT, KEY(a));
INSERT INTO t1 VALUES (1),(2),(3);
SELECT MIN(a) FROM t1 WHERE a > 1.5;
#CLI: 3; expected 2
#ERR: - (no error)
