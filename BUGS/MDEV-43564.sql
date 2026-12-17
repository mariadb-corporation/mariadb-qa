# Connector/C required: the INSERT is prepared with one MYSQL_TYPE_TIME parameter of 40 days, then of 178956971 days; ref bug report for the C testcase
CREATE TABLE t1 (a TIME);
INSERT INTO t1 VALUES ('960:00:00');
INSERT INTO t1 VALUES (?);
#CLI: '960:00:00' as text gives ERROR 1292; the parameter of 40 days stores 838:59:59 and of 178956971 days 08:00:00, with no error and no warning; expected error 1292
#ERR: - (no error)
