ALTER TABLE mysql.general_log MODIFY event_time DATETIME NOT NULL;
SET GLOBAL log_output='TABLE';
SET GLOBAL general_log=1;
SELECT 1;

ALTER TABLE mysql.slow_log MODIFY start_time DATETIME NOT NULL;
SET GLOBAL log_output='TABLE';
SET GLOBAL slow_query_log=1;
SET SESSION slow_query_log=1;
SET SESSION long_query_time=0;
