# Connector/J required: the default yearIsDateType=true; getObject() and getDate() read the YEAR value 0000, in the text and the binary protocol
CREATE OR REPLACE TABLE t1 (c1 YEAR);
INSERT INTO t1 VALUES (0);
SELECT c1 FROM t1;
#CLI: getObject() and getDate() throw java.lang.IllegalArgumentException from Date.valueOf(); expected a value or an SQLException
#ERR: - (no error)
