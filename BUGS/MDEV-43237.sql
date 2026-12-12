CREATE TABLE t1 (a INT, b TIME);
INSERT INTO t1 VALUES (1, '100:00:00'), (2, '01:00:00');
CREATE TABLE t2 (a INT);
INSERT INTO t2 VALUES (1), (1), (1);
SELECT TO_CHAR(b, 'HH24:MI') FROM t1;
SELECT DISTINCT TO_CHAR(b, 'HH24:MI') FROM t1;
SELECT (SELECT TO_CHAR(b, 'HH24:MI') FROM t1 WHERE t1.a = t2.a) FROM t2;
SELECT TO_CHAR(TIME'-01:02:03', 'HH24:MI:SS');
#CLI: 100:0 and 01:00 from the DISTINCT, and 100:00, 100:0, 100:0 from the subquery; expected 100:00 where 100:0 shows. 01:02:03 for the negative TIME; expected -01:02:03
#ERR: - (no error)
