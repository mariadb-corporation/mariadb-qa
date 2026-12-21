# Requires standard master/slave setup, binlog_format=ROW on master, and on the slave: SET GLOBAL slave_run_triggers_for_rbr=YES; SET GLOBAL slave_exec_mode=IDEMPOTENT;
CREATE TABLE t1 (a INT);
CREATE GLOBAL TEMPORARY TABLE t2 (a INT) ON COMMIT PRESERVE ROWS;
CREATE TRIGGER tr1 AFTER DELETE ON t1 FOR EACH ROW INSERT INTO t2 VALUES (OLD.a);
INSERT INTO t1 VALUES (1);
SELECT COUNT(*) FROM t1;
#CLI: slave gives 0, expected 1
#ERR: [ERROR] Slave SQL: Error executing row event: 'Failed to open test.t2', Gtid 0-1-4, Internal MariaDB error code: 1944
