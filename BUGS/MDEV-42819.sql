CREATE TABLE t1 (c TIME, KEY (c));
INSERT INTO t1 VALUES ('00:00:00'),('00:00:01');
SELECT COUNT(*) FROM t1 WHERE c >= -0.5;
SELECT COUNT(*) FROM t1 IGNORE INDEX (c) WHERE c >= -0.5;
#CLI: 1, then 2; expected 2 and 2
#ERR: - (no error)

CREATE TABLE t1 (c TIME, KEY (c));
INSERT INTO t1 VALUES ('00:00:00'),('00:00:01');
DELETE FROM t1 WHERE c >= -0.5;
SELECT c FROM t1;
#CLI: 00:00:00; expected no rows
#ERR: - (no error)
