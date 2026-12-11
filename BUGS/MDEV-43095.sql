# Requires the files t1.csv and t2.json of the MTR testcase in the directory of the test database; ref bug report for MTR testcase
INSTALL SONAME 'ha_connect';
CREATE TABLE t1 ENGINE=CONNECT TABLE_TYPE=CSV FILE_NAME='t1.csv' HEADER=1;
CREATE TABLE t2 ENGINE=CONNECT TABLE_TYPE=JSON FILE_NAME='t2.json';
CREATE TABLE t3 ENGINE=CONNECT TABLE_TYPE=BSON FILE_NAME='t2.json';
SELECT b FROM t1 WHERE a = 2;
SELECT b FROM t2 WHERE a = 2;
SELECT b FROM t3 WHERE a = 2;
#CLI: 99.999 for each SELECT, with warning 1105 "Out of range value 1500.000 for column 'b' at row 1" (1264 and 1105 for t3); expected 1500
#ERR: - (no error)
