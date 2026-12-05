# ColumnStore required (ENGINE=ColumnStore); the InnoDB table t2 is the reference
CREATE TABLE t1 (a INT UNSIGNED, b INT) ENGINE=ColumnStore;
CREATE TABLE t2 (a INT UNSIGNED, b INT) ENGINE=InnoDB;
INSERT INTO t1 VALUES (15, -3);
INSERT INTO t2 VALUES (15, -3);
SELECT a MOD b FROM t1;
SELECT a MOD b FROM t2;
#CLI: 15; expected 0
#ERR: - (no error)
