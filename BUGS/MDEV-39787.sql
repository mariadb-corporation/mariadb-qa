CREATE TABLE t3(c0 INT NOT NULL);
INSERT INTO t3 VALUES (1), (2), (3);
SELECT MAX(subq0.c1) OVER (PARTITION BY t3.c0) FROM t3 INNER JOIN (SELECT t3.c0 AS c1 FROM t3 WHERE ((t3.c0 > (-t3.c0)) OR (t3.c0 > 0))) AS subq0 ON (t3.c0 < subq0.c1);
DROP TABLE t3;
#CLI: rows 2, 3 and 3; expected 3, 3 and 3
#ERR: - (no error)

CREATE TABLE t1 (a INT);
INSERT INTO t1 VALUES (1),(2),(3);
SELECT MAX(dt1.b) OVER (PARTITION BY t1.a) AS w FROM t1 JOIN (SELECT a AS b FROM t1) AS dt1 ON t1.a < dt1.b;
DROP TABLE t1;
#CLI: rows 2, 3 and 3; expected 3, 3 and 3
#ERR: - (no error)
