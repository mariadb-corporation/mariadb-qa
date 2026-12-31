# mysqld options required for replay:  --log_bin
SET SESSION debug_dbug= '+d,fault_injection_new_file_rotate_event';
FLUSH LOGS;
SET SESSION sql_log_bin= 0;
