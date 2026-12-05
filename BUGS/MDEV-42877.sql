CREATE TABLE t1 (a YEAR, b YEAR);
INSERT INTO t1 VALUES (1999, 1999), (2000, 2001);
SELECT COUNT(*) FROM t1 WHERE a = 1999 AND a <> b;
#CLI: 1; expected 0 (a and b are both 1999 in the first row)
#ERR: - (no error)
