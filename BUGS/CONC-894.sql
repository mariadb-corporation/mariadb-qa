# Connector/C required: a prepared statement fetches d into a MYSQL_TYPE_STRING buffer
CREATE OR REPLACE TABLE t1 (a INT PRIMARY KEY, d DOUBLE(5,2) ZEROFILL);
INSERT INTO t1 VALUES (1, 1.5), (2, 999.99);
SELECT d FROM t1 ORDER BY a;
#CLI: row 2 gives '01.50', the value of row 1, and mysql_stmt_fetch() returns 0; expected '999.99', as the text protocol gives
#ERR: - (no error)
