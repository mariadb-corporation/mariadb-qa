INSTALL SONAME 'ha_connect';
CREATE TABLE t1 (a INT NOT NULL, b SMALLINT) ENGINE=CONNECT TABLE_TYPE=JSON FILE_NAME='t1.json';
CREATE TABLE t2 (a INT NOT NULL, b SMALLINT) ENGINE=CONNECT TABLE_TYPE=BSON FILE_NAME='t2.json';
INSERT INTO t1 VALUES (1, 300);
INSERT INTO t2 VALUES (1, 300);
#CLI: ERROR 1296 (HY000): Got error 122 'Unsupported typ 3' from CONNECT, on each INSERT; expected both rows written
#ERR: write_row: Unsupported typ 3
#ERR: Exception 777: Unsupported typ 3
