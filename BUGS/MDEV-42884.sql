# Replication setup required. Replica: STOP SLAVE, SET GLOBAL slave_parallel_threads=4, GTID mode (the default). Primary: run the first five lines, the INSERT INTO t2 from a second connection while the first ALTER TABLE runs, then kill -9 the primary and restart it, run the last three lines, then START SLAVE on the replica.
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
INSERT INTO t1 SELECT seq, seq FROM seq_1_to_500000;
CREATE TABLE t2 (a INT PRIMARY KEY) ENGINE=InnoDB;
SET SESSION binlog_alter_two_phase= 1;
ALTER TABLE t1 ADD COLUMN c INT, ALGORITHM=COPY;
INSERT INTO t2 SELECT seq FROM seq_1_to_50000;
SET SESSION binlog_alter_two_phase= 1;
ALTER TABLE t1 ADD COLUMN c INT;
INSERT INTO t1 VALUES (0, 0, 0);
