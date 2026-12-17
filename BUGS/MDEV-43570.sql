# Needs log_bin=ON and the BLACKHOLE plugin
SET binlog_format= ROW;
CREATE TABLE t1 (a INT) ENGINE=BLACKHOLE PARTITION BY HASH (a) PARTITIONS 2;
UPDATE t1 SET a= 1;
#CLI: Query OK, 0 rows affected; Rows matched: 0  Changed: 0  Warnings: 0 (without PARTITION BY: Warning 1105 Row events are not logged for UPDATE statements that modify BLACKHOLE tables in row format. Table(s): 't1.')
#ERR: - (no error)
