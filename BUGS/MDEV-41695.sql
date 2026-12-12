CREATE TABLE t (id INT, v INT);
INSERT INTO t VALUES (1,0),(1,1),(1,2),(2,10),(2,11),(2,12);
SELECT DISTINCT CASE WHEN 1 THEN id ELSE id END AS grp, AVG(v) AS avg_v, CASE WHEN 1 THEN STD(v) ELSE STD(v) END AS std_v FROM t GROUP BY id;
#CLI: one row, 1, 11.0000, 0.8165; expected 1, 1.0000, 0.8165 and 2, 11.0000, 0.8165
#ERR: - (no error)
