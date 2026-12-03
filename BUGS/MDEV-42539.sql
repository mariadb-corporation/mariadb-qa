# mysqld options required for replay: --max_allowed_packet=1073741824
CREATE TABLE t1 (a LONGBLOB NOT NULL, b LONGBLOB NOT NULL) ENGINE=CSV;
INSERT INTO t1 VALUES ('1','1'),('2','2'),('3','3');
UPDATE t1 SET a= REPEAT('a',1073741824), b= REPEAT('b',1073741824) WHERE a= '2';
SELECT a FROM t1;
CHECK TABLE t1;
#CLI: UPDATE gives ERROR 3 (Errcode: 14 "Bad address"), then SELECT gives rows 1 and 3; expected rows 1, 2 and 3
#CLI: CHECK TABLE gives Corrupt; expected OK
#ERR: - (no error)
