CREATE TABLE t1 (s SET('x','y'), KEY (s));
INSERT INTO t1 VALUES (''), ('x'), ('y');
SELECT COUNT(*) FROM t1 WHERE s = '  ';
#CLI: 0; expected 1 (as with IGNORE INDEX (s))
#ERR: - (no error)
