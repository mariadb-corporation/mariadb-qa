# mysqld options required for replay:  --log-bin
# a second client holds BACKUP STAGE START; BACKUP STAGE BLOCK_COMMIT; open while the SELECT below runs
CREATE OR REPLACE SEQUENCE s1 ENGINE=InnoDB;
SELECT @@gtid_binlog_pos;
SET SESSION lock_wait_timeout=1;
SELECT NEXTVAL(s1);
SELECT @@gtid_binlog_pos;
DROP SEQUENCE s1;
#CLI: NEXTVAL(s1) gives ERROR 1205 and @@gtid_binlog_pos moves on, so an event group was written while the second client held BLOCK_COMMIT
#ERR: - (no error)

# mysqld options required for replay:  --log-bin
# the second client takes BACKUP STAGE START; BACKUP STAGE BLOCK_COMMIT; during the sleep below, and holds it over the COMMIT
CREATE OR REPLACE TABLE t1 (a INT) ENGINE=InnoDB;
CREATE OR REPLACE TABLE t2 (a INT) ENGINE=MyISAM;
BEGIN;
INSERT INTO t1 VALUES (1);
INSERT INTO t2 VALUES (1);
SELECT @@gtid_binlog_pos;
SELECT SLEEP(5);
SET SESSION lock_wait_timeout=1;
COMMIT;
SELECT @@gtid_binlog_pos;
DROP TABLE t1, t2;
#CLI: COMMIT gives ERROR 1205 and @@gtid_binlog_pos moves on; the group written is the InnoDB statement with a ROLLBACK after it
#ERR: - (no error)
