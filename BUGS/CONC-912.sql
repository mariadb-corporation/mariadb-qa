# Connector/C required: the SELECT through a prepared statement, fetched into a MYSQL_TYPE_STRING buffer of 4 bytes with an error flag
SELECT 'abcdefghij' UNION ALL SELECT NULL UNION ALL SELECT 'ab';
#CLI: row 2 (NULL): mysql_stmt_fetch() 0 and error flag 1, the flag of row 1; expected error flag 0
#ERR: - (no error)
