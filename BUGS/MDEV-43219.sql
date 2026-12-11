# Requires a server started with --log-bin --binlog-storage-engine=innodb, and the mariadb-backup steps of the # Shell lines; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1);
# Shell: mariadb-backup --backup --target-dir=<full>
INSERT INTO t1 VALUES (2);
INSERT INTO t1 VALUES (3);
SET GLOBAL innodb_log_checkpoint_now= 1;
SELECT @@gtid_binlog_pos;
# Shell: mariadb-backup --backup --target-dir=<inc> --incremental-basedir=<full>; mariadb-backup --prepare --target-dir=<full>; mariadb-backup --prepare --target-dir=<full> --incremental-dir=<inc>; stop the server, empty the datadir, mariadb-backup --copy-back --target-dir=<full>, start the server
SELECT * FROM t1;
SELECT @@gtid_binlog_pos;
#CLI: 1, 2, 3 and 0-1-2; expected 1, 2, 3 and 0-1-4, the position before the incremental backup
#ERR: - (no error)
