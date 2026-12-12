INSTALL SONAME 'ha_connect';
CREATE TABLE t1 (a INT NOT NULL, b INT) ENGINE=CONNECT TABLE_TYPE=BSON LRECL=256 OPTION_LIST='Pretty=1';
INSERT INTO t1 VALUES (1, 10), (2, 20), (3, 30);
UPDATE t1 SET b = 11 WHERE a = 1;
INSERT INTO t1 VALUES (4, 40);
DELETE FROM t1 WHERE a = 3;
#CLI: ERROR 1296 (HY000): Got error 174 'Unexpected value near } ...' from CONNECT, on the INSERT and on the DELETE; expected no error
#ERR: OpenTable: Unexpected value near }
