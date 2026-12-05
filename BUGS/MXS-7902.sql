# MaxScale required: readwritesplit with a primary and a replica; each read goes to another server than the statement it reports on
CREATE TABLE t1 (c1 INT);
INSERT INTO t1 VALUES (1);
UPDATE t1 SET c1=2;
SELECT ROW_COUNT();
#CLI: 0; expected 1
#ERR: - (no error)
SELECT CAST('1x' AS SIGNED);
SHOW WARNINGS;
#CLI: no row; expected Warning 1292 Truncated incorrect INTEGER value: '1x'
#ERR: - (no error)
SET sql_mode='';
INSERT INTO t1 VALUES ('2x');
SELECT @@warning_count;
#CLI: 0; expected 1
#ERR: - (no error)
