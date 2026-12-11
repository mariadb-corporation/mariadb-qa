CREATE TABLE t2 (c1 INT, c7 CHAR(1), c8 BINARY(1), c11 SET('a','b','c','d'));
CREATE TABLE t3 (c2 INT, c3 INT);
INSERT INTO t2 VALUES (3580, 'x', X'01', 'a,b,d');
INSERT INTO t3 VALUES (6342, 3580);
SELECT COUNT(DISTINCT t2.c8) AS col_1 FROM t2 AS t2 CROSS JOIN t3 AS t3 ON (t3.c3 = t2.c1) WHERE NOT t3.c2 IS NULL GROUP BY t3.c2, t2.c7 HAVING (MIN(t2.c11) >= 6) ORDER BY t2.c7 DESC;
CREATE VIEW V_t3_7e0b8e91 AS SELECT * FROM t3 AS t3 WHERE (t3.c2 IS NOT NULL);
SELECT COUNT(DISTINCT t2.c8) AS col_1 FROM t2 CROSS JOIN V_t3_7e0b8e91 ON (V_t3_7e0b8e91.c3 = t2.c1) GROUP BY t2.c7, V_t3_7e0b8e91.c2 HAVING MIN(t2.c11) >= 6 ORDER BY t2.c7 DESC;
#CLI: empty set from the view query; expected one row (1), as from the table query
#ERR: - (no error)

CREATE TABLE t1 (c1 INT, c2 INT);
CREATE TABLE t2 (c1 INT, c2 SET('a','b','c','d'));
INSERT INTO t1 VALUES (6342, 3580),(6343, 3581);
INSERT INTO t2 VALUES (3580, 'a,b,d'), (3581, 'b,c,d');
CREATE VIEW v1 AS SELECT t1.c2 AS view_link, t2.c2 AS set_col FROM t1 JOIN t2 ON t1.c2 = t2.c1;
SELECT COUNT(*) FROM t1 JOIN t2 ON t1.c2 = t2.c1 GROUP BY t1.c1 HAVING MIN(t2.c2) >= 6;
SELECT COUNT(*) FROM v1 GROUP BY v1.view_link HAVING MIN(v1.set_col) >= 6;
#CLI: empty set from the view query; expected two rows (1 and 1), as from the table query
#ERR: - (no error)

CREATE TABLE t1 (c SET('x','y','z'));
INSERT INTO t1 VALUES ('x,y'), ('z');
SELECT MAX(c) + 0 FROM t1;
SELECT m + 0 FROM (SELECT MAX(c) AS m FROM t1) dt;
#CLI: 0, with the warning Truncated incorrect INTEGER value: 'z'; expected 4, as from the derived table
#ERR: - (no error)

CREATE TABLE t1 (c SET('x','y','z'), KEY (c));
INSERT INTO t1 VALUES ('x,y'), ('z'), ('x,y');
SELECT c, MAX(c) + 0 FROM t1 GROUP BY c;
#CLI: 0 and 0; expected 3 and 4, as with IGNORE INDEX (c)
#ERR: - (no error)
