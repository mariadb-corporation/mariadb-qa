# Connector/C required: each INSERT is prepared with one parameter: MYSQL_TYPE_DATE 2001-13-01, MYSQL_TYPE_DATETIME 2001-01-01 24:00:00, MYSQL_TYPE_TIME 10:60:00 and MYSQL_TYPE_NEWDECIMAL 'abc'; ref bug report for the C testcase
CREATE TABLE t1 (d DATE, dt DATETIME, t TIME, c DECIMAL(10,2));
INSERT INTO t1 (d) VALUES (?);
INSERT INTO t1 (dt) VALUES (?);
INSERT INTO t1 (t) VALUES (?);
INSERT INTO t1 (c) VALUES (?);
#CLI: in strict mode each parameter is stored as zero (0000-00-00, 0000-00-00 00:00:00, 00:00:00, 0.00) with one warning; expected error 1292 (1366 for the decimal), as the same text gives
#ERR: - (no error)
