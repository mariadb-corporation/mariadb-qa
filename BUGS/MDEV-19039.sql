CREATE TABLE t1 (i INT);
INSERT INTO t1 VALUES (1), (1), (2), (2), (3), (3);
SELECT i, SUM(i) OVER () FROM t1 GROUP BY i;
SELECT i, SUM(i) OVER () FROM t1 GROUP BY i WITH ROLLUP;
#CLI: the WITH ROLLUP SELECT gives SUM(i) OVER () = 9 in each row; expected 6
#ERR: - (no error)

CREATE TABLE t1 (i INT);
INSERT INTO t1 VALUES (1),(2),(3),(4),(5);
SELECT i, SUM(i) OVER (ORDER BY i) FROM t1 GROUP BY i;
SELECT i, SUM(i) OVER (ORDER BY i) FROM t1 GROUP BY i WITH ROLLUP;
#CLI: the WITH ROLLUP SELECT gives SUM(i) OVER (ORDER BY i) = 5, 6, 8, 11, 15, 20; expected NULL, 1, 3, 6, 10, 15
#ERR: - (no error)

CREATE TABLE t1 (i INT, j INT);
INSERT INTO t1 VALUES (1,1), (1,1), (2,2), (2,2), (3,3), (3,3);
SELECT i, i, SUM(i) FROM t1 GROUP BY i WITH ROLLUP;
#CLI: the total row gives NULL, 3, 12; expected NULL, NULL, 12
#ERR: - (no error)

CREATE TABLE t1 (a INT) ENGINE=InnoDB;
INSERT INTO t1 VALUES (10), (20), (30);
SELECT a, a AS c2 FROM t1 GROUP BY a WITH ROLLUP;
#CLI: the total row gives NULL, 30; expected NULL, NULL
#ERR: - (no error)

CREATE TABLE t1 (c BIT(8));
INSERT INTO t1 VALUES (1),(2);
SELECT c FROM t1 GROUP BY c WITH ROLLUP;
SELECT HEX(c) FROM (SELECT c FROM t1 GROUP BY c WITH ROLLUP) dt;
#CLI: the total row (row 3) gives c = 0x02 in both SELECTs; expected NULL
#ERR: - (no error)
