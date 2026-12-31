# Requires MTR & multiple connections (a second connection runs KILL QUERY on the CREATE once it reaches the sync point); ref bug report for MTR testcase
SET debug_sync= 'create_table_select_before_lock SIGNAL reached WAIT_FOR go';
CREATE GLOBAL TEMPORARY TABLE g ON COMMIT PRESERVE ROWS SELECT 1 AS a;
SHOW TABLES;
#CLI: the CREATE fails with ERROR 70100: Query execution was interrupted, but SHOW TABLES still lists g, and nothing is written to the binary log
#ERR: - (no error)
