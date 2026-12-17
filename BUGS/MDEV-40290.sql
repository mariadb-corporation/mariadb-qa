CREATE TABLE t0 (c0 INT);
INSERT INTO t0 VALUES (1);
SELECT vc FROM (SELECT QUOTE(b.c0) AS vc FROM t0 AS a LEFT JOIN t0 AS b ON FALSE) dt WHERE vc = 'NULL';
#CLI: no rows on ES 10.6; expected one row, the string NULL
#ERR: - (no error)
