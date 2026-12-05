CREATE TABLE t1 (a INET6);
INSERT INTO t1 VALUES ('::1'), ('::2');
CREATE TABLE t2 (b CHAR(4));
INSERT INTO t2 VALUES ('E');
SELECT COUNT(*) FROM t1 WHERE a NOT IN (SELECT b FROM t2);
DELETE FROM t1 WHERE a NOT IN (SELECT b FROM t2);
SELECT COUNT(*) FROM t1;
#CLI: 2 and 0; expected 0 and 2 (a NOT IN (SELECT b FROM t2) is TRUE and not NULL, so the DELETE removes both rows)
#ERR: - (no error)
