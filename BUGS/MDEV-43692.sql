CREATE TABLE t1 (a VARCHAR(10) COLLATE utf8mb4_nopad_bin, b CHAR(10) COLLATE utf8mb4_nopad_bin AS (a) VIRTUAL, KEY (b));
INSERT INTO t1 (a) VALUES ('a  '),('a '),('a'),('b');
SELECT COUNT(*) FROM (SELECT a FROM t1 GROUP BY a) AS dt;
SELECT LENGTH(a) FROM t1 ORDER BY a LIMIT 1;
CREATE TABLE t2 (a VARBINARY(10), b BINARY(10) AS (a) VIRTUAL, KEY (b));
INSERT INTO t2 (a) VALUES ('a\0'),('a'),('b');
SELECT COUNT(*) FROM (SELECT a FROM t2 GROUP BY a) AS dt;
DROP TABLE t1, t2;
#CLI: 2, 3 and 2; expected 4, 1 and 3
#ERR: - (no error)
