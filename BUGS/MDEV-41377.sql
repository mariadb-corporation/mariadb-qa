CREATE TABLE t1 (a INT, KEY(a));
INSERT INTO t1 VALUES (1),(2),(3);
SELECT MIN(a) FROM t1 WHERE a > 1.5;
#CLI: 3; expected 2
#ERR: - (no error)

CREATE TABLE t1 (a TINYINT NOT NULL, b INT, KEY (a, b));
INSERT INTO t1 VALUES (127, 1), (2, 5);
SELECT MAX(b) FROM t1 WHERE a = 2000;
#CLI: 1; expected NULL (no row has a = 2000)
#ERR: - (no error)
CREATE TABLE t2 (c YEAR, KEY (c));
INSERT INTO t2 VALUES (2155), (2001);
SELECT MAX(c) FROM t2 WHERE c <= (SELECT COUNT(*) + 50 FROM t2);
#CLI: 2001; expected NULL (COUNT(*) with the same WHERE is 0)
#ERR: - (no error)
