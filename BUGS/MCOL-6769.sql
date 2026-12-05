# ColumnStore required (ENGINE=ColumnStore); the InnoDB table t2 is the reference
CREATE TABLE t1 (a INT UNSIGNED) ENGINE=ColumnStore;
CREATE TABLE t2 (a INT UNSIGNED) ENGINE=InnoDB;
INSERT INTO t1 VALUES (15);
INSERT INTO t2 VALUES (15);
SELECT ROUND(a, -1) FROM t1;
SELECT ROUND(a, -1) FROM t2;
#CLI: 15; expected 20
#ERR: - (no error)
