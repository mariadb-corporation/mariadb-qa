CREATE TABLE t1 (s SET('x','y'), KEY (s));
INSERT INTO t1 VALUES (''), ('x'), ('y');
SELECT COUNT(*) FROM t1 WHERE s = '  ';
#CLI: 0; expected 1 (as with IGNORE INDEX (s))
#ERR: - (no error)

SET sql_mode='';
CREATE TABLE t1 (e ENUM('x','y') COLLATE utf8mb4_unicode_ci, KEY (e));
INSERT INTO t1 VALUES (''), ('x'), ('y');
SELECT COUNT(*) FROM t1 WHERE e = CHAR(5);
#CLI: 0; expected 1 (as with IGNORE INDEX (e))
#ERR: - (no error)
