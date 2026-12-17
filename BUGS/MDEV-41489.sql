CREATE TABLE t1 (a TIMESTAMP PRIMARY KEY);
CREATE TABLE t2 (b INT);
INSERT INTO t1 VALUES ('0000-00-00 00:00:00'),('2001-01-01 00:00:00');
INSERT INTO t2 VALUES (1);
SELECT b IN (SELECT a FROM t1) AS with_key, b IN (SELECT a FROM t1 IGNORE INDEX (PRIMARY)) AS ignore_index FROM t2;
#CLI: 0, 1; expected the same value in both columns
#ERR: - (no error)
