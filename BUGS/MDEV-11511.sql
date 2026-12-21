SET NAMES utf8mb4;
CREATE TABLE t1 (a VARCHAR(10) CHARACTER SET latin1, b INT);
INSERT INTO t1 VALUES ('ä', 1), ('abc', 2);
SELECT a, (a, b) IN (('ä', 1), ('abc', 2)) AS r, a IN ('ä', 'abc') AS s FROM t1;
SELECT a FROM t1 WHERE (a, b) IN (('ä', 1), ('abc', 2));
#CLI: abc; expected ä and abc, the rows with s = 1 in the select list
#ERR: - (no error)
