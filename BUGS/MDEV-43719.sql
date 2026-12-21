CREATE TABLE t1 (a INT) ENGINE=InnoDB STATS_PERSISTENT=1 PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (100));
CREATE TABLE t2 (a INT) ENGINE=InnoDB STATS_PERSISTENT=1;
INSERT INTO t2 VALUES (1), (2), (3);
ANALYZE TABLE t1, t2;
ALTER TABLE t1 EXCHANGE PARTITION p0 WITH TABLE t2;
SELECT table_name, n_rows FROM mysql.innodb_table_stats WHERE database_name = 'test' ORDER BY table_name;
#CLI: one row, t2 0 (the statistics of p0 moved to t2); expected also the row t1#P#p0 3 (the statistics of t2)
#ERR: - (no error)
