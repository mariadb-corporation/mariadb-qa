# Connector/J required: ResultSetMetaData of the SELECT, getPrecision() and getColumnDisplaySize() of each column
CREATE OR REPLACE TABLE t1 (b LONGBLOB, g GEOMETRY, p POINT, lt LONGTEXT, mb MEDIUMBLOB);
SELECT * FROM t1;
#CLI: getPrecision() and getColumnDisplaySize() are -1 for b, g and p; expected no negative value
#ERR: - (no error)
