# Requires MTR & multiple connections; ref bug report for MTR testcase
# mysqld options required for replay:  --log_bin --log-bin-trust-function-creators=0
CREATE FUNCTION f3() RETURNS INT READS SQL DATA RETURN 3;
CREATE USER u@localhost;
GRANT CREATE ROUTINE, BINLOG ADMIN ON *.* TO u@localhost;
SET SESSION sql_log_bin= 0;
CREATE FUNCTION f1() RETURNS INT RETURN 1;
ALTER FUNCTION f3 MODIFIES SQL DATA;
SET SESSION sql_log_bin= 0;
CREATE FUNCTION f2() RETURNS INT DETERMINISTIC RETURN 2;
#CLI: all three statements succeed with sql_log_bin=0; expected ER_BINLOG_UNSAFE_ROUTINE (twice) and ER_BINLOG_CREATE_ROUTINE_NEED_SUPER
#ERR: - (no error)
