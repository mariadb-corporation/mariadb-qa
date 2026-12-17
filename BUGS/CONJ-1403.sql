# Connector/J required: ResultSetMetaData of the SELECT, getColumnDisplaySize() of the UUID column
CREATE OR REPLACE TABLE t1 (u UUID, i INET6, ch CHAR(36));
INSERT INTO t1 VALUES (UUID(), '::1', 'x');
SELECT * FROM t1;
#CLI: getColumnDisplaySize() of u is 144; expected 36, as getPrecision() gives
#ERR: - (no error)
