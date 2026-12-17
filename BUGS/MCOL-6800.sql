# ColumnStore required (ENGINE=ColumnStore); the InnoDB table t2 is the reference
CREATE TABLE t1 (a TIME) ENGINE=ColumnStore;
CREATE TABLE t2 (a TIME) ENGINE=InnoDB;
INSERT INTO t1 VALUES ('10:00:00'), ('-10:00:00');
INSERT INTO t2 VALUES ('10:00:00'), ('-10:00:00');
SELECT MAX(a), MIN(a) FROM t1;
SELECT MAX(a), MIN(a) FROM t2;
#CLI: -10:00:00 10:00:00; expected 10:00:00 -10:00:00
#ERR: - (no error)
