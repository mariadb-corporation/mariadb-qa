INSTALL SONAME 'ha_duckdb';
CREATE TABLE t1 (a INT PRIMARY KEY, s VARCHAR(10)) ENGINE=DuckDB;
INSERT INTO t1 VALUES (1, 'q'), (2, 'w'), (3, 'e'), (4, 'r'), (5, 't'), (6, 'y'), (7, 'u'), (8, 'i'), (9, 'o'), (10, 'p'), (11, 'a'), (12, 's'), (13, 'd'), (14, 'f'), (15, 'g'), (16, 'h'), (17, 'j'), (18, 'k'), (19, 'l'), (20, 'z'), (21, 'x'), (22, 'c'), (23, 'v'), (24, 'b'), (25, 'n'), (26, 'm');
SELECT s FROM t1 GROUP BY s LIMIT 5;
SELECT s, SUM(a) FROM t1 GROUP BY s WITH ROLLUP LIMIT 1;
#CLI: groups in no order, such as e h y a n, and NULL 351; expected a b c d e, and a 11
#ERR: - (no error)
