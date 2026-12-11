# mysqld options required for replay:  --innodb-log-file-size=4M; after the SET of innodb_log_archive, attach gdb with a breakpoint on log_t::archive_create() when its caller is log_t::archive_new_write(), and kill the server at the second hit, while the INSERT and the SET of innodb_log_checkpoint_now repeat; then start the server, run the second INSERT and the SELECT, kill the server with kill -9, start it, and run the SELECT again; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY AUTO_INCREMENT, b VARCHAR(255)) ENGINE=InnoDB;
SET GLOBAL innodb_log_archive= ON;
INSERT INTO t1 (b) SELECT REPEAT('a', 200) FROM seq_1_to_300;
SET GLOBAL innodb_log_checkpoint_now= ON;
INSERT INTO t1 (b) SELECT REPEAT('b', 200) FROM seq_1_to_1000;
SELECT COUNT(*) FROM t1;
SELECT COUNT(*) FROM t1;
#CLI: the first SELECT gives 33100, and the SELECT after the kill gives 32100, with no error: the 1000 rows of the second INSERT are lost
#ERR: [Note] InnoDB: Starting crash recovery from checkpoint LSN=8303018
#ERR: [Note] InnoDB: End of log at LSN=8376141
#ERR: [Note] InnoDB: Starting crash recovery from checkpoint LSN=8303018
#ERR: [Note] InnoDB: End of log at LSN=8376141
#ERR: debug builds, at the first start after the crash: void log_t::clear_mmap(): Assertion `write_lsn >= first_lsn' failed.
