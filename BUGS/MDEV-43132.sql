SET sql_mode='';
CREATE TABLE t1 (a CHAR(2));
INSERT INTO t1 VALUES (123.456e0);
SELECT a, CAST(123.456e0 AS CHAR(2)) AS c FROM t1;
#CLI: a 1e, c 12; expected 12 for both
#ERR: - (no error)
