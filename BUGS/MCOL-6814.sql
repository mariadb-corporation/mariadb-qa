# ColumnStore required (ENGINE=ColumnStore); the InnoDB table t2 is the reference
CREATE TABLE t1 (a INT) ENGINE=ColumnStore;
CREATE TABLE t2 (a INT) ENGINE=InnoDB;
INSERT INTO t1 VALUES (127), (240229);
INSERT INTO t2 VALUES (127), (240229);
SELECT a, CAST(a AS DATE) FROM t1 ORDER BY a;
SELECT a, CAST(a AS DATE) FROM t2 ORDER BY a;
#CLI: 2026-01-27 (the year of the clock) and NULL; expected 2000-01-27 and 2024-02-29
#ERR: - (no error)
