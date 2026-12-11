CREATE TABLE t1 (a INT);
INSERT INTO t1 VALUES (5);
CREATE TABLE t2 (a INET6);
INSERT IGNORE INTO t2 SELECT a FROM t1;
ALTER IGNORE TABLE t1 MODIFY a INET6;
SELECT t1.a AS altered, t2.a AS inserted FROM t1, t2;
#CLI: altered NULL, inserted ::; expected the same value for both
#ERR: - (no error)
