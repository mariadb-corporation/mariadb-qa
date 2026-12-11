CREATE TABLE t1 (a INT);
INSERT INTO t1 VALUES (1), (2);
CREATE VIEW v1 AS SELECT a FROM t1;
SELECT MIN(a) + a FROM v1 WHERE a >= ANY (SELECT a FROM v1) GROUP BY a;
SELECT MIN(a) + a FROM v1 WHERE a >= ALL (SELECT a FROM v1) GROUP BY a;
SELECT AVG(a) OVER () FROM v1 WHERE a < ANY (SELECT a FROM v1);
#CLI: no rows from each of the three; expected 2 and 4, then 4, then 1.0000
#ERR: - (no error)
