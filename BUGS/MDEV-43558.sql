# Connector/C required: each INSERT is prepared with one MYSQL_TYPE_DOUBLE parameter of NaN, +Inf and -Inf in turn; ref bug report for the C testcase
CREATE TABLE t1 (d DOUBLE, n DECIMAL(10,2), i INT, b BIGINT, u BIGINT UNSIGNED);
INSERT INTO t1 (d) VALUES (?);
INSERT INTO t1 (n) VALUES (?);
INSERT INTO t1 (i) VALUES (?);
INSERT INTO t1 (b) VALUES (?);
INSERT INTO t1 (u) VALUES (?);
#CLI: n stores 0.00 for NaN, +Inf and -Inf; i stores 0, b -9223372036854775808 and u 9223372036854775808 for NaN; no error and no warning; expected error 1264, as d gives
#ERR: - (no error)
