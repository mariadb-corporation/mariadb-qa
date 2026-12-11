# Needs the partition plugin.
CREATE TABLE t1 (a INT) WITH SYSTEM VERSIONING PARTITION BY SYSTEM_TIME LIMIT 2 SUBPARTITION BY HASH (a) SUBPARTITIONS 2 (PARTITION p0 HISTORY, PARTITION p1 HISTORY, PARTITION pn CURRENT);
INSERT INTO t1 VALUES (2), (4);
UPDATE t1 SET a = a + 10;
UPDATE t1 SET a = a + 10 WHERE a = 12;
FLUSH TABLES;
CHECK TABLE t1;
#CLI: CHECK TABLE gives error "Found a misplaced row", error "Subpartition p1sp0 returned error" and error "Upgrade required. Please do "REPAIR TABLE `t1`" or dump/reload to fix it!"; expected status OK
#ERR: - (no error)
