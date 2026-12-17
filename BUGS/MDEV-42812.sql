# Requires MTR, Galera with wsrep_gtid_mode=1 and an async primary; the last statement runs on the other Galera node; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1,1),(2,1);
SET SESSION binlog_alter_two_phase=1;
ALTER TABLE t1 ADD UNIQUE KEY (b);
ALTER TABLE mysql.gtid_slave_pos FORCE;
#CLI: optimized builds of 11.4 and newer: the last ALTER TABLE never returns, and that node applies no more write sets
#ERR: debug builds, on the other Galera node: Assertion `!in_transaction || thd->in_active_multi_stmt_transaction()' failed

# Requires MTR, Galera with wsrep_gtid_mode=1 and an async primary; the assertion is on the other Galera node; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1,1),(2,1);
SET SESSION binlog_alter_two_phase=1;
ALTER TABLE t1 ADD KEY (b);
