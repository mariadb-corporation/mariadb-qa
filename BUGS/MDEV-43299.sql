SET NAMES utf8mb4;
CREATE TABLE t1 (a INT, b VARBINARY(4), s VARCHAR(4) CHARACTER SET utf8mb4);
INSERT INTO t1 VALUES (1, 0x41, 'ääää'), (2, 0x42, 'b');
CREATE TABLE t2 (a INT);
INSERT INTO t2 VALUES (1), (1), (1);
SELECT LENGTH(CONCAT(b, s)), LENGTH(CONCAT_WS(b, s, s)), LENGTH(ELT(1, s, b)), LENGTH(MAKE_SET(3, b, s)), LENGTH(TRIM(BOTH b FROM s)), LENGTH(SUBSTRING_INDEX(s, b, 1)) FROM t1 WHERE a = 1;
SELECT LENGTH(c1), LENGTH(c2), LENGTH(c3), LENGTH(c4), LENGTH(c5), LENGTH(c6) FROM (SELECT DISTINCT CONCAT(b, s) AS c1, CONCAT_WS(b, s, s) AS c2, ELT(1, s, b) AS c3, MAKE_SET(3, b, s) AS c4, TRIM(BOTH b FROM s) AS c5, SUBSTRING_INDEX(s, b, 1) AS c6 FROM t1 WHERE a = 1) AS d;
SELECT HEX((SELECT CONCAT(b, s) FROM t1 WHERE t1.a = t2.a)) FROM t2;
#CLI: 8, 12, 4, 9, 4, 4 bytes from the derived table; expected 9, 17, 8, 10, 8, 8 as SELECT gives. 9, 8, 8 bytes from the subquery (41C3A4C3A4C3A4C3A4, then 41C3A4C3A4C3A4C3); expected 9 in every row
#ERR: - (no error)
