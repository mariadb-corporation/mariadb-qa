# Connector/J required: yearIsDateType=false and useServerPrepStmts=true; getObject() reads the YEAR column through the binary protocol
CREATE OR REPLACE TABLE t1 (id INT PRIMARY KEY, c1 YEAR);
INSERT INTO t1 VALUES (1, 1901), (2, 2020), (3, 2155);
SELECT c1 FROM t1 ORDER BY id;
#CLI: getObject() gives 569, -801 and 550; expected 1901, 2020 and 2155, as the text protocol gives
#ERR: - (no error)
