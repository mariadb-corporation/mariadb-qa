CREATE TABLE t1 (i INT, d DOUBLE);
INSERT INTO t1 VALUES (1, 1e20), (2, 1), (3, 1), (4, 1);
SELECT i, d, SUM(d) OVER w1 AS s, AVG(d) OVER w1 AS a, SUM(d) OVER w2 AS f FROM t1 WINDOW w1 AS (ORDER BY i ROWS BETWEEN 1 PRECEDING AND CURRENT ROW), w2 AS (ORDER BY i ROWS BETWEEN CURRENT ROW AND 1 FOLLOWING);
#CLI: row 4 gives 0, 0 and -1 for s, a and f; expected 2, 1 and 1 (each frame of 1 and 1 gives 0, where 2 is right)
#ERR: - (no error)
