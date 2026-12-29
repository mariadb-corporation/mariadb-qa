# Requires the data directory on /dev/shm, as the log must be memory-mapped; ref bug report for MTR testcase
# mysqld options required for replay:  --max_allowed_packet=1G --innodb_log_file_size=4M --innodb_compression_level=0
CREATE TABLE t (b LONGBLOB) KEY_BLOCK_SIZE=1;
BEGIN;
INSERT INTO t VALUES (REPEAT('x',200000000));
SET GLOBAL innodb_log_archive=ON;
ROLLBACK;
