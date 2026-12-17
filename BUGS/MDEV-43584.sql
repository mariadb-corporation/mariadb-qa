# Requires two sessions: run the ALTER in a second session, and while it waits for the metadata lock run the next SELECT and COMMIT in the first session; ref bug report for MTR testcase
SET GLOBAL query_cache_size= 1048576;
SET GLOBAL query_cache_type= 1;
SET SESSION query_cache_type= 1;
CREATE TABLE t1 (a INT) ENGINE=MyISAM PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (10), PARTITION p1 VALUES LESS THAN MAXVALUE);
INSERT INTO t1 VALUES (1), (20);
BEGIN;
SELECT COUNT(*) FROM t1;
ALTER TABLE t1 DROP PARTITION p0;
SELECT COUNT(*) FROM t1;
COMMIT;
BEGIN;
SELECT COUNT(*) FROM t1;
COMMIT;
#CLI: 2 from the last SELECT (from the query cache); expected 1
#ERR: - (no error)
