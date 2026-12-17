INSTALL SONAME 'ha_connect';
CREATE TABLE t1 (a INT NOT NULL, b INT NOT NULL) ENGINE=CONNECT TABLE_TYPE=CSV;
CREATE TABLE t2 (a INT NOT NULL, b INT NOT NULL) ENGINE=CONNECT TABLE_TYPE=BSON;
INSERT INTO t1 VALUES (1, 10), (1, 20), (2, 30);
INSERT INTO t2 VALUES (1, 10), (2, 20);
ALTER TABLE t1 ADD UNIQUE KEY (a);
CREATE INDEX i1 ON t2 (a);
SELECT b FROM t1 WHERE a = 2;
SELECT b FROM t2 WHERE a = 2;
#CLI: ERROR 1296 (HY000): Got error 122 'Open error 2 in mode rb on .../test/t1.cnx: No such file or directory' from CONNECT, and the same for t2.dnx; expected 30 and 20
#ERR: index_init CONNECT: Open error 2 in mode rb on .../test/t1.cnx: No such file or directory, then [ERROR] Got error 122 when reading table './test/t1'
