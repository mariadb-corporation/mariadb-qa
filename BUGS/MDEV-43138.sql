# mysqld options required for replay:  --innodb-log-file-size=4M; after the SET, wait until Innodb_lsn_last_checkpoint reaches Innodb_lsn_current, kill the server with kill -9, rename ib_logfile0 to ib_<L>.log as SET GLOBAL innodb_log_archive=ON does (L is the current LSN minus (the current LSN minus the first_lsn at offset 8 of ib_logfile0) modulo (the size of ib_logfile0 minus 12288), written as 16 hex digits), then start the server and run the SELECT; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY AUTO_INCREMENT, b VARCHAR(255)) ENGINE=InnoDB;
INSERT INTO t1 (b) SELECT REPEAT('a', 200) FROM seq_1_to_30000;
SET GLOBAL innodb_max_dirty_pages_pct= 0;
SELECT COUNT(*) FROM t1;
#CLI: ERROR 2002 (HY000): Can't connect to local server through socket 'socket.sock' (111); the server does not start
#ERR: [ERROR] InnoDB: Did not find any checkpoint after LSN=4194304
#ERR: [Warning] InnoDB: Renaming ib_0000000000003000.log to ib_logfile0
#ERR: [ERROR] InnoDB: Failed to rename log from ib_0000000000003000.log to ./ib_logfile0 (error 2)
#ERR: [ERROR] InnoDB: Plugin initialization aborted with error Generic error
#ERR: [ERROR] Plugin 'InnoDB' registration as a STORAGE ENGINE failed.
#ERR: [ERROR] Unknown/unsupported storage engine: InnoDB
#ERR: [ERROR] Aborting
