# Start from a fresh server start, so that the CREATE TABLE is the first DDL statement. After the INSERT: kill -9 the server, write the byte 0x01 at offset 8192 of ddl_recovery.log in the data directory, start the server, then run the SELECT
CREATE TABLE t1 (a INT) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1);
SELECT * FROM t1;
#CLI: ERROR 1146 (42S02): Table 'test.t1' doesn't exist
#ERR: [Note] DDL_LOG: Crash recovery executed 1 entries
