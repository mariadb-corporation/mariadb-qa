CREATE TABLE t1 (c DATE, KEY (c));
INSERT INTO t1 VALUES ('0000-00-00'), ('2001-06-15');
DELETE FROM t1 WHERE c = '5';
SELECT COUNT(*) FROM t1 WHERE c = '5';
#CLI: 1; expected 0, as the DELETE with the same WHERE ran first (without KEY (c) the DELETE removes the row)
#ERR: - (no error)
