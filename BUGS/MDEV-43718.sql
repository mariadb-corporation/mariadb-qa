# Binary protocol required: INSERT INTO t1 VALUES (?) is prepared and run with one MYSQL_TYPE_NEWDECIMAL parameter, '12abc' and then '1.5.5'; ref bug report for the MTR testcase
SET sql_mode= 'STRICT_ALL_TABLES';
CREATE TABLE t1 (a DECIMAL(10,2));
INSERT INTO t1 VALUES (?);
INSERT INTO t1 VALUES (?);
#CLI: in strict mode the parameter '12abc' is stored as 12.00 and '1.5.5' as 1.50, with no warning; expected error 1265, as the same text gives
#ERR: - (no error)
