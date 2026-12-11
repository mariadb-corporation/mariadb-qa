# A second connection as the long user is required; ref bug report for MTR testcase
SET GLOBAL log_output= 'TABLE', general_log= ON, slow_query_log= ON, long_query_time= 0;
SET NAMES utf8mb4;
CREATE USER '€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€'@localhost;
#CLI: - (no client output); a statement of that user is in neither mysql.general_log nor mysql.slow_log; expected one row in each
#ERR: [ERROR] Failed to write to mysql.general_log: Can't write data (possible incorrect log table structure), and the same for mysql.slow_log
