# mysqld options required for replay:  --log_bin
SET binlog_format=ROW;
SET GLOBAL binlog_large_commit_threshold=10485760;
CREATE TABLE t (c LONGTEXT);
SET gtid_seq_no=1;
SET GLOBAL gtid_strict_mode=1;
INSERT INTO t VALUES (REPEAT('a',10485760));
SHOW MASTER STATUS;
