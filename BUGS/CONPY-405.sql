# Connector/Python required: a query without parameters fetches the rows through the text protocol
CREATE TABLE t1 (c1 YEAR, c2 INT ZEROFILL, c3 TINYINT ZEROFILL, c4 BIGINT ZEROFILL, c5 INT ZEROFILL);
INSERT INTO t1 VALUES (0, 0, 0, 0, 5);
SELECT CONCAT_WS(' ', c1, c2, c3, c4, c5) FROM t1;
SELECT c1 FROM t1;
SELECT c2 FROM t1;
SELECT c3 FROM t1;
SELECT c4 FROM t1;
SELECT c5 FROM t1;
#CLI: SELECT c1 to c4: ValueError: invalid literal for int() with base 10: ''; expected 0, as the binary protocol gives. SELECT c5: 5
#ERR: - (no error)
