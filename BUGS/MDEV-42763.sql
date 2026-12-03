CREATE TABLE t1 (a VARCHAR(10) CHARACTER SET utf16);
INSERT INTO t1 VALUES ('1.0'), ('2');
SELECT COUNT(*) FROM t1 WHERE a IN (1, 'x');
SELECT COUNT(*) FROM (SELECT a FROM t1 GROUP BY a) dt WHERE a IN (1, 'x');
#CLI: 1, then 0; expected 1 and 1, as with condition_pushdown_for_derived=off
#ERR: - (no error)

CREATE TABLE t1 (a VARCHAR(10) CHARACTER SET utf16);
INSERT INTO t1 VALUES ('1.0'), ('2');
SET in_predicate_conversion_threshold=2;
SELECT COUNT(*) FROM t1 WHERE a IN (1, 'x');
#CLI: 0; expected 1, as with the default in_predicate_conversion_threshold
#ERR: - (no error)

CREATE TABLE t1 (a VARCHAR(10) CHARACTER SET ucs2);
INSERT INTO t1 VALUES ('1.0'), ('2');
SELECT COUNT(*) FROM (SELECT a FROM t1 GROUP BY a) dt WHERE CASE a WHEN 1 THEN 1 WHEN 'x' THEN 1 ELSE 0 END = 1;
#CLI: 0; expected 1, as without the derived table
#ERR: - (no error)
