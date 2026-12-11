# Connector/J required: useServerPrepStmts=true; getString() reads the ZEROFILL columns through the binary protocol
CREATE OR REPLACE TABLE t1 (c1 TINYINT ZEROFILL, c2 SMALLINT ZEROFILL, c3 MEDIUMINT ZEROFILL, c4 INT ZEROFILL, c5 BIGINT ZEROFILL);
INSERT INTO t1 VALUES (5, 5, 5, 5, 5);
SELECT c1, c2, c3, c4, c5 FROM t1;
#CLI: getString() gives 5 5 5 5 5; expected 005 00005 00000005 0000000005 00000000000000000005, as the text protocol gives
#ERR: - (no error)
