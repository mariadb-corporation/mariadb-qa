# Connector/C required: a prepared statement whose mysql_stmt_store_result() fails, then mysql_stmt_fetch() on the same statement
SELECT (SELECT 1 UNION SELECT 2);
#CLI: mysql_stmt_store_result() fails with 1242, then the application crashes with SIGSEGV in mysql_stmt_fetch(), a call of a NULL fetch_row_func; expected an error from mysql_stmt_fetch()
#ERR: - (no error)
