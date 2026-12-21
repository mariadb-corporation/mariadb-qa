# Requires MTR & Galera; ref bug report for MTR testcase
CREATE GLOBAL TEMPORARY TABLE t1 ON COMMIT PRESERVE ROWS SELECT 1 AS a;
SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'test' AND table_name = 't1';
#CLI: node 2 gives 0, expected 1
#ERR: - (no error)
