# Requires a server restart after XA PREPARE, and a copy of t1.ibd and t1.cfg as t2.ibd and t2.cfg after FLUSH TABLES ... FOR EXPORT; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1);
XA START 'x';
INSERT INTO t1 VALUES (2);
XA END 'x';
XA PREPARE 'x';
SET lock_wait_timeout= 1;
FLUSH TABLES t1 FOR EXPORT;
UNLOCK TABLES;
XA ROLLBACK 'x';
CREATE TABLE t2 (a INT PRIMARY KEY) ENGINE=InnoDB;
ALTER TABLE t2 DISCARD TABLESPACE;
ALTER TABLE t2 IMPORT TABLESPACE;
SELECT COUNT(*) FROM t2;
#CLI: FLUSH TABLES t1 FOR EXPORT gives OK at once, where ERROR 1205 is right; SELECT COUNT(*) FROM t2 gives 2, so the export holds the row that XA ROLLBACK removed from t1
#ERR: - (no error)
