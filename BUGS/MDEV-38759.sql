CREATE TEMPORARY TABLE t1 (a INT, b BLOB NOT NULL DEFAULT 'x');
ALTER TABLE t1 FORCE;
INSERT INTO t1 (a) VALUES (1);
SELECT COUNT(*) FROM t1 WHERE b = 'x';
#CLI: 0; expected 1, as the new row gets the DEFAULT 'x' of b
#ERR: - (no error)
