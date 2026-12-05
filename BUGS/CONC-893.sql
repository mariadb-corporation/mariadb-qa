# Connector/C required: the application reads an option file with [client] compress=0 and multi-statements=0, through MYSQL_READ_DEFAULT_FILE and MYSQL_READ_DEFAULT_GROUP "client"
SHOW SESSION STATUS LIKE 'Compression';
SELECT 1; SELECT 2;
#CLI: Compression ON, and SELECT 1; SELECT 2 runs in one mysql_query() call; expected Compression OFF and a syntax error, as with no option file
#ERR: - (no error)
