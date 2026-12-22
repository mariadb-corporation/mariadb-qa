# Requires MTR & Galera; ref bug report for MTR testcase
CREATE GLOBAL TEMPORARY TABLE t1 ON COMMIT PRESERVE ROWS SELECT 1 AS a;
SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'test' AND table_name = 't1';
#CLI: node 2 gives 0, expected 1
#ERR: - (no error)

# Requires MTR & replication; kill the master during the copy, once the CREATE is in the binary log; ref bug report for MTR testcase
CREATE GLOBAL TEMPORARY TABLE t9 ENGINE=InnoDB ON COMMIT PRESERVE ROWS SELECT seq AS a FROM seq_1_to_50000000;
SELECT COUNT(*) FROM information_schema.TABLES WHERE table_schema='test' AND table_name='t9';
#CLI: after the restart the master gives 0 and the slave gives 1, expected the same
#ERR: - (no error)
