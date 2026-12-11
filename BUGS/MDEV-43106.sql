# The PIVOT table needs the port of the server in OPTION_LIST (3306 here); ref bug report for MTR testcase
INSTALL SONAME 'ha_connect';
CREATE TABLE t1 (a INT NOT NULL, b CHAR(10) NOT NULL, c DOUBLE);
INSERT INTO t1 VALUES (1, 'x', 1500);
CREATE TABLE t2 ENGINE=CONNECT TABLE_TYPE=PROXY TABNAME=t1;
CREATE TABLE t3 ENGINE=CONNECT TABLE_TYPE=PIVOT TABNAME=t1 OPTION_LIST='PivotCol=b,FncCol=c,port=3306,user=root';
SELECT c FROM t2;
SELECT x FROM t3;
#CLI: 10.000000000000000000000 for each SELECT, with warning 1105 "Out of range value 1500.00000000000000000000 for column 'c' at row 1" (column 'x' for t3); expected 1500
#ERR: - (no error)
