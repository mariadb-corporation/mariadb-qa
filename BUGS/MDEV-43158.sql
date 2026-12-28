# Requires MTR: run the ALTER TABLE in a second connection, kill -9 the server after the checkpoint, then restart it before the SELECT; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1);
SET DEBUG_SYNC='innodb_alter_inplace_before_commit SIGNAL parked WAIT_FOR ever';
ALTER TABLE t1 FORCE, ALGORITHM=INPLACE;
SET DEBUG_SYNC='now WAIT_FOR parked';
SET GLOBAL innodb_log_checkpoint_now=ON;
SELECT * FROM t1;
#CLI: ERROR 1030 (HY000): Got error 194 "Tablespace is missing for a table" from storage engine InnoDB
#ERR: [ERROR] InnoDB: Refusing to load './test/t1.ibd' (id=9, flags=0x15); dictionary contains id=8, flags=0x15

# Requires MTR: run the RENAME TABLE in a second connection, kill -9 the server after the checkpoint, then restart it before the SELECT; ref bug report for MTR testcase
CREATE TABLE t1 (a INT) ENGINE=InnoDB;
SET DEBUG_SYNC='after_innobase_rename_table SIGNAL p WAIT_FOR never';
RENAME TABLE t1 TO t2;
SET DEBUG_SYNC='now WAIT_FOR p';
SET GLOBAL innodb_log_checkpoint_now=ON;
SELECT * FROM t1;
#CLI: ERROR 1030 (HY000): Got error 194 "Tablespace is missing for a table" from storage engine InnoDB
#ERR: [ERROR] InnoDB: Cannot open datafile for read-only: './test/t1.ibd' OS error: 71
