CREATE TABLE t1 (a YEAR, KEY (a));
INSERT INTO t1 VALUES (2001),(2005);
CREATE TABLE t2 (b INT, KEY (b));
INSERT INTO t2 VALUES (1),(5),(2001);
SELECT COUNT(*) FROM t1 JOIN t2 ON a = b WHERE b = 5;
#CLI: 1; expected 0
#ERR: - (no error)
DELETE t1 FROM t1 JOIN t2 ON a = b WHERE b = 5;
SELECT COUNT(*) FROM t1;
#CLI: 1; expected 2
#ERR: - (no error)
