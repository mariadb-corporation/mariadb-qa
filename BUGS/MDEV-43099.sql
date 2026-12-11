# Requires the file t1.csv of the MTR testcase in the directory of the test database; ref bug report for MTR testcase
INSTALL SONAME 'ha_connect';
CREATE TABLE t1 ENGINE=CONNECT TABLE_TYPE=CSV FILE_NAME='t1.csv' HEADER=1;
SELECT b FROM t1;
#CLI: 2147483647, with warning 1105 "Out of range value for column b at row 1"; expected 3000000000
#ERR: - (no error)
