# Needs log_bin=ON
RESET MASTER;
CREATE TABLE t1 (a INT);
SET SESSION gtid_seq_no= 18446744073709551615;
INSERT INTO t1 VALUES (1);
INSERT INTO t1 VALUES (2);
SELECT @@gtid_binlog_pos;
SHOW BINLOG EVENTS;
#CLI: 0-100-0 with server_id=100, then ERROR 1220 (HY000): Error when executing command SHOW BINLOG EVENTS: Wrong offset or I/O error
#ERR: - (no error)
