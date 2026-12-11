# Replication setup required; run the SQL on the master
SET binlog_format= ROW;
SET timestamp= UNIX_TIMESTAMP('2001-01-01 10:00:00');
CREATE TABLE t1 (id INT PRIMARY KEY, b INT) WITH SYSTEM VERSIONING PARTITION BY SYSTEM_TIME INTERVAL 1 HOUR STARTS '2001-01-01 09:00:00' AUTO;
INSERT INTO t1 VALUES (1, 0);
SET timestamp= UNIX_TIMESTAMP('2001-01-01 12:00:00');
REPLACE INTO t1 VALUES (2, 0), (1, 1);
SET timestamp= UNIX_TIMESTAMP('2001-01-01 13:00:00');
DELETE HISTORY FROM t1 BEFORE SYSTEM_TIME '2001-01-01 12:30:00';
#CLI: - (no error on the master); on the replica, SHOW SLAVE STATUS gives Slave_SQL_Running No and Last_SQL_Errno 1032; expected the replica to apply the DELETE HISTORY
#ERR: [ERROR] mariadbd: Can't find record in 't1'
#ERR: [ERROR] Slave SQL: Could not execute Delete_rows_v1 event on table test.t1; Can't find record in 't1', Error_code: 1032; handler error HA_ERR_KEY_NOT_FOUND; the event's master log binlog.000001, end_log_pos 0, Gtid 0-1-7, Internal MariaDB error code: 1032
#ERR: [ERROR] Error running query, slave SQL thread aborted. Fix the problem, and restart the slave SQL thread with "SLAVE START". We stopped at log 'binlog.000001' position 1832; GTID position '0-1-6'

# Replication setup required; run the SQL on the master
SET binlog_format= ROW;
SET timestamp= UNIX_TIMESTAMP('2001-01-01 10:00:00');
CREATE TABLE t2 (id INT PRIMARY KEY, b INT) WITH SYSTEM VERSIONING PARTITION BY SYSTEM_TIME LIMIT 1 (PARTITION p0 HISTORY, PARTITION p1 HISTORY, PARTITION p2 HISTORY, PARTITION pn CURRENT);
INSERT INTO t2 VALUES (1, 0), (2, 0);
SET timestamp= UNIX_TIMESTAMP('2001-01-01 11:00:00');
UPDATE t2 SET b = 1 WHERE id = 1;
SET timestamp= UNIX_TIMESTAMP('2001-01-01 12:00:00');
REPLACE INTO t2 VALUES (3, 0), (2, 1);
ALTER TABLE t2 DROP PARTITION p0;
SELECT COUNT(*) FROM t2 FOR SYSTEM_TIME ALL;
#CLI: 4 on the master, 3 on the replica; expected the same count on both
#ERR: - (no error)
