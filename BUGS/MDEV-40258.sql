CREATE TABLE a (d INT, f DOUBLE);
INSERT INTO a VALUES (1, 1), (2, NULL);
CREATE VIEW v0 AS SELECT d AS g, VARIANCE(f) AS h, COUNT(DISTINCT d) AS cd FROM a GROUP BY 1;
SELECT h FROM v0 WHERE h IS NULL;
#CLI: no rows; expected one row, NULL
#ERR: - (no error)

CREATE TABLE t1 (g INT, x INT, KEY (g));
INSERT INTO t1 VALUES (1,NULL),(2,5),(3,NULL),(4,7);
SELECT g, VARIANCE(x) AS v FROM t1 FORCE INDEX (g) GROUP BY g HAVING v IS NULL;
#CLI: the groups 1 (NULL) and 2 (0.0000); expected the groups 1 and 3
#ERR: - (no error)
