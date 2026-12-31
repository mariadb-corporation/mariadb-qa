# mysqld options required for replay:  --log-bin=master-bin
FLUSH BINARY LOGS;
SET SESSION sql_log_bin= 0;
PURGE BINARY LOGS TO 'master-bin.000002';
SHOW BINARY LOGS;
FLUSH BINARY LOGS;
PURGE BINARY LOGS BEFORE NOW() + INTERVAL 1 DAY;
SHOW BINARY LOGS;
#CLI: both PURGE statements return OK but SHOW BINARY LOGS still lists master-bin.000001 (and .000002)
#ERR: - (no error)

# mysqld options required for replay:  --log_bin
SET SESSION debug_dbug= '+d,fault_injection_new_file_rotate_event';
FLUSH LOGS;
PURGE BINARY LOGS BEFORE NOW();
