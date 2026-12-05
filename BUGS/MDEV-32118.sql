# Requires two connections: the first one runs LOCK TABLES and keeps the lock, the second one runs the last two statements; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
LOCK TABLES t1 WRITE;
SET SESSION max_statement_time=1;
CHECK TABLE t1;
#CLI: test.t1 check Error Query was interrupted: execution time limit 1.0 sec exceeded, then test.t1 check error Corrupt; expected: no Corrupt row, as the table is not damaged
#ERR: - (no error)
