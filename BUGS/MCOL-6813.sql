# ColumnStore required (ENGINE=ColumnStore); the InnoDB table t2 is the reference
CREATE TABLE t1 (a INT UNSIGNED) ENGINE=ColumnStore;
CREATE TABLE t2 (a INT UNSIGNED) ENGINE=InnoDB;
INSERT INTO t1 VALUES (5);
INSERT INTO t2 VALUES (5);
SELECT MAKETIME(a, 1, 1) FROM t1;
SELECT MAKETIME(a, 1, 1) FROM t2;
#CLI: NULL; expected 05:01:01
#ERR: - (no error)
