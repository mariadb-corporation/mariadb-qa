# Requires a replica with slave_parallel_threads=2 and a second primary connection that runs BEGIN; SELECT COUNT(*) FROM t1; before each ALTER and COMMIT; after it; run STOP SLAVE and START SLAVE on the replica while the first ALTER waits; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1), (2);
SET SESSION binlog_alter_two_phase= 1;
ALTER TABLE t1 ADD COLUMN b INT, ALGORITHM=COPY;
ALTER TABLE t1 ADD COLUMN c INT, ALGORITHM=COPY;
#CLI: while the second ALTER waits on the primary, no Slave_worker on the replica runs it; expected: a worker runs it from its START ALTER
#ERR: - (no error)
