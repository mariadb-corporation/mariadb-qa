# Connector/C required: a prepared statement fetches a into a signed MYSQL_TYPE_LONG buffer, with MYSQL_REPORT_DATA_TRUNCATION on
CREATE TABLE t1 (a BIGINT UNSIGNED);
INSERT INTO t1 VALUES (18446744073709551615);
SELECT a FROM t1;
#CLI: the buffer gets -1, mysql_stmt_fetch() returns 0 and the error flag is 0; expected MYSQL_DATA_TRUNCATED and the error flag set
#ERR: - (no error)
