# Debug build required. The connect lines are the reconnect command of the mariadb client, which opens a new connection
SHOW GLOBAL STATUS LIKE 'Connections';
SET GLOBAL debug_dbug='+d,thread_id_overflow';
connect
SELECT CONNECTION_ID();
SET GLOBAL debug_dbug='';
SHOW GLOBAL STATUS LIKE 'Connections';
connect
SELECT CONNECTION_ID();
SHOW GLOBAL STATUS LIKE 'Connections';
#CLI: Connections 4, then 4294967294, then 1 after the second reconnect; expected a count that does not go down
#ERR: - (no error)
