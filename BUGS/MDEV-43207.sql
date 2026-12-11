# Needs the partition plugin.
SET timestamp= UNIX_TIMESTAMP('2001-01-01 10:00:00');
CREATE TABLE t1 (id INT PRIMARY KEY, b INT) ENGINE=InnoDB WITH SYSTEM VERSIONING PARTITION BY SYSTEM_TIME LIMIT 1 (PARTITION p0 HISTORY, PARTITION p1 HISTORY, PARTITION p2 HISTORY, PARTITION pn CURRENT);
INSERT INTO t1 VALUES (1, 0), (2, 0);
SET timestamp= UNIX_TIMESTAMP('2001-01-01 11:00:00');
UPDATE t1 SET b = 1 WHERE id = 1;
SET timestamp= UNIX_TIMESTAMP('2001-01-01 12:00:00');
UPDATE t1 SET b = 1 WHERE id = 2;
SELECT COUNT(*) FROM t1 FOR SYSTEM_TIME ALL WHERE row_end = '2001-01-01 11:00:00';
#CLI: 0; expected 1 (the history row of id 1 is in p0)
#ERR: - (no error)

# Replication setup required; run the SQL on the master
SET binlog_format= ROW;
SET timestamp= UNIX_TIMESTAMP('2001-01-01 10:00:00');
CREATE TABLE t1 (id INT PRIMARY KEY, b INT) ENGINE=InnoDB WITH SYSTEM VERSIONING PARTITION BY SYSTEM_TIME LIMIT 1 (PARTITION p0 HISTORY, PARTITION p1 HISTORY, PARTITION p2 HISTORY, PARTITION pn CURRENT);
INSERT INTO t1 VALUES (1, 0), (2, 0);
SET timestamp= UNIX_TIMESTAMP('2001-01-01 11:00:00');
UPDATE t1 SET b = 1 WHERE id = 1;
SET timestamp= UNIX_TIMESTAMP('2001-01-01 12:00:00');
UPDATE t1 SET b = 1 WHERE id = 2;
DELETE HISTORY FROM t1 BEFORE SYSTEM_TIME '2001-01-01 11:30:00';
#CLI: - (no error on the master); on the replica, SHOW SLAVE STATUS gives Slave_SQL_Running No and Last_SQL_Errno 1032; expected the replica to apply the DELETE HISTORY
#ERR: [ERROR] mariadbd: Can't find record in 't1'
#ERR: [ERROR] Slave SQL: Could not execute Delete_rows_v1 event on table test.t1; Can't find record in 't1', Error_code: 1032; handler error HA_ERR_KEY_NOT_FOUND; the event's master log master-bin.000001, end_log_pos 0, Gtid 0-1-5, Internal MariaDB error code: 1032
#ERR: [Warning] Slave: Can't find record in 't1' Error_code: 1032
#ERR: [ERROR] Error running query, slave SQL thread aborted. Fix the problem, and restart the slave SQL thread with "SLAVE START". We stopped at log 'master-bin.000001' position 1539; GTID position '0-1-4'
