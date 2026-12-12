CREATE TABLE t1 (a ENUM('a','b'));
INSERT INTO t1 VALUES ('a'),('b');
CREATE TABLE t2 (b INT);
INSERT INTO t2 VALUES (0);
SELECT COUNT(*) FROM t1 WHERE GREATEST(a,'k') IN (SELECT b FROM t2);
SET optimizer_switch='semijoin=off';
SELECT COUNT(*) FROM t1 WHERE GREATEST(a,'k') IN (SELECT b FROM t2);
#CLI: 0, then 2 with semijoin=off; expected 2 both times (GREATEST(a,'k') is 'k', which is 0 as a number)
#ERR: - (no error)
