# Replication setup required, with a parallel replica (slave_parallel_threads=4, innodb_lock_wait_timeout=2) that runs the XA statements; --log-slave-updates=0 on the replica for the crash; the MTR testcase is in the bug report
STOP SLAVE;
SET GLOBAL slave_parallel_threads= 4;
SET GLOBAL innodb_lock_wait_timeout= 2;
START SLAVE;
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1);
SET SESSION sql_log_bin= 0;
XA START 'x';
UPDATE t1 SET a= 2 WHERE a= 1;
XA END 'x';
XA PREPARE 'x';
SET SESSION binlog_alter_two_phase= 1;
SET SESSION debug_dbug= "+d,negate_xid_from_gtid";
ALTER TABLE t1 ADD COLUMN b INT, ALGORITHM=COPY;
SET SESSION sql_log_bin= 0;
XA COMMIT 'x';
