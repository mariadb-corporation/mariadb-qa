# Connector/C required: each column fetched through a prepared statement into a MYSQL_TYPE_LONGLONG buffer
CREATE TABLE t1 (t TIME, d DATE, dt DATETIME);
INSERT INTO t1 VALUES ('838:59:59', '2024-02-29', '2024-02-29 12:34:56');
SELECT t FROM t1;
SELECT d FROM t1;
SELECT dt FROM t1;
#CLI: 838, 2024 and 2024, each with MYSQL_DATA_TRUNCATED; expected 8385959, 20240229 and 20240229123456
#ERR: - (no error)
