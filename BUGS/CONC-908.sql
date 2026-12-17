# Connector/C required: the SELECT fetches a into a MYSQL_TIME through a prepared statement, and the UPDATE sends that MYSQL_TIME back as its MYSQL_TYPE_TIME parameter
CREATE TABLE t1 (a TIME, b TIME);
INSERT INTO t1 (a) VALUES ('300:00:00');
SELECT a FROM t1;
UPDATE t1 SET b= '300:00:00';
SELECT a, b FROM t1;
#CLI: b is 44:00:00; expected 300:00:00
#ERR: - (no error)
