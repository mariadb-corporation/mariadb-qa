# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb --binlog_format=ROW; needs a second connection, ref bug report for MTR testcase. The second connection runs the BEGIN and the INSERT ... SELECT, and the COMMIT after the FLUSH BINARY LOGS. Restart the server at the end
CREATE TABLE t1 (a INT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
BEGIN;
INSERT INTO t1 SELECT seq, REPEAT('y', 1000) FROM seq_1_to_100;
FLUSH BINARY LOGS;
COMMIT;
PURGE BINARY LOGS TO 'binlog-000001.ibb';
SHOW BINLOG EVENTS IN 'binlog-000001.ibb' LIMIT 3;
#CLI: PURGE BINARY LOGS deletes binlog-000000.ibb with no warning, and SHOW BINLOG EVENTS gives ERROR 29 (HY000): File './binlog-000000.ibb' not found (Errcode: 2 "No such file or directory"); the server does not start again
#ERR: [ERROR] mariadbd: File './binlog-000000.ibb' not found (Errcode: 2 "No such file or directory"), then [ERROR] Can't init tc log and [ERROR] Aborting at the restart
