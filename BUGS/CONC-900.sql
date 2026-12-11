# Connector/C required: a prepared statement fetches a into a MYSQL_TYPE_FLOAT buffer, with MYSQL_REPORT_DATA_TRUNCATION on
CREATE TABLE t1 (id INT, a DOUBLE);
INSERT INTO t1 VALUES (1, 0.5), (2, 16777217), (3, 1e300);
SELECT a FROM t1 ORDER BY id;
#CLI: the buffer gets 0.5, 16777216 and inf, and mysql_stmt_fetch() returns 0 with the error flag 0 for each row; expected MYSQL_DATA_TRUNCATED and the error flag for 16777217 and 1e300
#ERR: - (no error)
