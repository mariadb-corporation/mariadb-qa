# mysqld options required for replay:  --log_bin
CREATE TABLE t1 (a INT) ENGINE=INNODB;
CREATE TABLE t2 (f INT) ENGINE=ARIA;
SET gtid_seq_no=1;
XA START 'a';
INSERT INTO t1 VALUES (1);
SET GLOBAL gtid_strict_mode=true;
INSERT INTO t2 VALUES (1);

SET GLOBAL event_scheduler= ON;
CREATE TABLE t (a INT) ENGINE=InnoDB;
CREATE EVENT e ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 2 SECOND DO ALTER TABLE t FORCE, ALGORITHM=COPY, LOCK=NONE;
BEGIN;
INSERT INTO t VALUES (1);
DO SLEEP(4);
COMMIT;
BEGIN;
INSERT INTO t VALUES (2);
SAVEPOINT sp;
INSERT INTO t VALUES (3);
ROLLBACK TO SAVEPOINT sp;
ROLLBACK;

# Requires a second connection; ref bug report for MTR testcase. The first connection runs the ALTER TABLE, and the second the BEGIN to the ROLLBACK while the ALTER TABLE is still copying
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
INSERT INTO t1 SELECT seq, seq FROM seq_1_to_500000;
ALTER TABLE t1 ADD c INT NULL, ALGORITHM=COPY, LOCK=NONE;
BEGIN;
UPDATE t1 SET b= 222 WHERE a = 2;
SAVEPOINT s1;
UPDATE t1 SET b= 123 WHERE a = 1;
ROLLBACK TO SAVEPOINT s1;
ROLLBACK;
SHOW SESSION STATUS LIKE 'Max_tmp_space_used';
#CLI: Max_tmp_space_used is 18446744073709551615 on an optimized server, expected a small value; a debug server stops with Assertion `(longlong) global_tmp_space_used >= 0' failed
#ERR: - (no error on an optimized server)
