# Connector/C required, debug build: one prepared statement for the three SELECTs, against a server with the metadata skip (10.6 and later)
CREATE TABLE t1 (a INT);
INSERT INTO t1 VALUES (1);
SELECT * FROM t1;
ALTER TABLE t1 ADD b INT;
SELECT * FROM t1;
SELECT * FROM t1;
#CLI: the first execute after the ALTER TABLE gives error 2057; the second aborts on Assertion `mysql->field_count == stmt->field_count' failed in mthd_stmt_read_execute_response(); expected error 2057 again
#ERR: - (no error)
