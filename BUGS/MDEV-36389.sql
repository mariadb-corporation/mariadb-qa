CREATE TABLE t1 (i INT, KEY (i));
INSERT INTO t1 VALUES (1), (1);
SELECT 0.5 IN (SELECT i FROM t1);
#CLI: 1; expected 0 (as with IGNORE INDEX (i))
#ERR: - (no error)

CREATE TABLE t1 (a TINYINT, KEY (a));
INSERT INTO t1 VALUES (0),(127);
SELECT 128 IN (SELECT a FROM t1);
#CLI: 1; expected 0 (as with IGNORE INDEX (a))
#ERR: - (no error)
