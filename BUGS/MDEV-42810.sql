CREATE TABLE t1 (g INT, c INT, KEY (g, c));
INSERT INTO t1 VALUES (1,1),(1,2),(1,3);
SELECT g, MAX(c) FROM t1 WHERE c < 1.5 GROUP BY g;
SELECT g, MIN(c) FROM t1 WHERE c > 1.5 GROUP BY g;
#CLI: both SELECTs return no row; expected g = 1 with MAX(c) = 1, and g = 1 with MIN(c) = 2 (MIN(c) is right on 11.8 and older)
#ERR: - (no error)
