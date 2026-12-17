# ColumnStore required (ENGINE=ColumnStore); the InnoDB table t2 is the reference
CREATE TABLE t1 (a DATE) ENGINE=ColumnStore;
CREATE TABLE t2 (a DATE) ENGINE=InnoDB;
INSERT INTO t1 VALUES ('2024-02-29');
INSERT INTO t2 VALUES ('2024-02-29');
SELECT a - INTERVAL 1 YEAR FROM t1;
SELECT a - INTERVAL 1 YEAR FROM t2;
#CLI: 2023-03-01; expected 2023-02-28
#ERR: - (no error)
