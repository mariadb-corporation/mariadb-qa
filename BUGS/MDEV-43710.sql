CREATE TABLE t1 (a INT, s BIGINT UNSIGNED AS ROW START INVISIBLE, e BIGINT UNSIGNED AS ROW END INVISIBLE, PERIOD FOR SYSTEM_TIME(s, e)) WITH SYSTEM VERSIONING ENGINE=InnoDB;
INSERT INTO t1 (a) VALUES (0);
XA START 'x';
INSERT INTO t1 (a) VALUES (1);
XA END 'x';
XA PREPARE 'x';
XA COMMIT 'x';
SELECT a, s IN (SELECT transaction_id FROM mysql.transaction_registry) AS registered FROM t1;
SELECT a FROM t1 FOR SYSTEM_TIME AS OF TIMESTAMP NOW(6);
#CLI: registered 0 for a = 1, then ERROR 4129 (HY000): TRX_ID 23 not found in `mysql.transaction_registry`; expected rows 0 and 1
#ERR: - (no error)
