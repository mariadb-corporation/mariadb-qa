# Connector/C required: a prepared statement, read with the unbuffered mysql_stmt_fetch(), with no mysql_stmt_store_result()
SELECT (SELECT 1 UNION SELECT 2);
#CLI: mysql_stmt_fetch() returns 1 and mysql_stmt_errno() gives 0, while mysql_errno() gives 1242; expected 1242 on the statement
#ERR: - (no error)
