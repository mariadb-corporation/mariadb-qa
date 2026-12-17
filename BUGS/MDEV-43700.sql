# Requires MTR, replication with binlog_format=ROW and two connections: hold BACKUP STAGE BLOCK_DDL on the second connection while the INSERT runs on the first; ref bug report for MTR testcase
CREATE TABLE t1 (a INT, KEY(a)) ENGINE=Aria;
BACKUP STAGE START;
BACKUP STAGE BLOCK_DDL;
SET SESSION lock_wait_timeout=1;
INSERT INTO t1 SELECT seq FROM seq_1_to_1000;
SELECT COUNT(*) FROM t1;
#CLI: ERROR 1205 (HY000): Lock wait timeout exceeded; try restarting transaction; 0 rows on the master and 1000 on the slave; expected the same count on both
#ERR: [ERROR] mariadbd: Got error '126 "Index is corrupted"' for './test/t1.MAI'
