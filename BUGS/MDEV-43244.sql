SET NAMES utf8mb4;
CREATE TABLE t1 (a INT);
INSERT INTO t1 VALUES (1), (2);
CREATE TABLE t2 (a INT);
INSERT INTO t2 VALUES (1), (1), (1);
SELECT JSON_ARRAY(), JSON_OBJECT();
SELECT * FROM (SELECT DISTINCT JSON_ARRAY() AS v, JSON_OBJECT() AS w FROM t1) AS d;
SELECT JSON_ARRAY() AS v UNION ALL SELECT JSON_OBJECT();
SELECT (SELECT JSON_ARRAY() FROM t1 WHERE t1.a = t2.a) FROM t2;
#CLI: '' and '' from the derived table, '' and '' from the UNION ALL, and [], '', '' from the subquery; expected [] and {} where '' shows
#ERR: - (no error)
