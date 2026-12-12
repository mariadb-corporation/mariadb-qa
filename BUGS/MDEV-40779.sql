CREATE TABLE t (c_int INT, c_big INT, c_dec INT);
INSERT INTO t VALUES (2,-1,12),(2,-1,NULL),(42,100,0);
SELECT DISTINCT c_int, CAST(AVG(c_int) AS SIGNED) FROM t GROUP BY c_int, c_dec HAVING AVG(c_big) <= c_int;
#CLI: no rows; expected the row 2, 2
#ERR: - (no error)

CREATE TABLE t1 (a INT, b INT);
INSERT INTO t1 VALUES (1,1),(1,3),(2,5),(2,9);
SELECT DISTINCT AVG(b), VAR_POP(b), STD(b), SUM(b)*1 FROM t1 GROUP BY a;
#CLI: the rows 7.0000, 4.0000, 2.0000, 4 and 7.0000, 4.0000, 2.0000, 14; expected 2.0000, 1.0000, 1.0000, 4 and 7.0000, 4.0000, 2.0000, 14
#ERR: - (no error)
