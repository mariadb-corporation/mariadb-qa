# mysqld options required for replay:  --log_bin
CREATE TABLE t (c BLOB);
SET binlog_format=ROW;
SET max_tmp_session_space_usage=65536;
BEGIN;
INSERT INTO t VALUES (REPEAT('a',40000)),(REPEAT('a',28000));
COMMIT;
