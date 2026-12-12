CREATE TABLE t (g INT, x INT);
INSERT INTO t VALUES (1,10),(1,10),(2,20),(2,20);
SELECT DISTINCT VAR_SAMP(x) FROM t GROUP BY g;
#CLI: two rows, 0.0000 and 0.0000; expected one row
#ERR: - (no error)

CREATE TABLE t1 (a INT, b INT, c DECIMAL(10,2), d DOUBLE);
INSERT INTO t1 VALUES (1,10,1.5,1.5),(2,10,1,1),(2,10,2,2);
SELECT DISTINCT AVG(b) FROM t1 GROUP BY a;
SELECT DISTINCT AVG(c) FROM t1 GROUP BY a;
SELECT DISTINCT AVG(d) FROM t1 GROUP BY a;
#CLI: two rows from each, with the same value twice: 10.0000, then 1.500000, then 1.5; expected one row from each
#ERR: - (no error)
