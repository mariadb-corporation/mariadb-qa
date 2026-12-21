# Requires a master and a slave with binlog_format=ROW; on the slave slave_parallel_threads=4 and the master connection 'm1' (CHANGE MASTER 'm1' TO ...); after the CREATE TABLE, insert the row 1 on the slave with sql_log_bin=0
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1);
#CLI: the connection 'm1' stops with error 1062, as expected
#ERR: [ERROR] Slave SQL: Could not execute Write_rows_v1 event on table test.t1; Duplicate entry '1' for key 'PRIMARY' ...; expected the prefix Master 'm1': as in the other lines of the connection
