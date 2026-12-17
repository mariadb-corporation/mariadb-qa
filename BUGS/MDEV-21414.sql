INSTALL SONAME 'ha_rocksdb';
CREATE TABLE t1 (f1 BLOB, f2 CHAR(1) CHARACTER SET latin1 NOT NULL, f3 TEXT NOT NULL, f4 TIMESTAMP, UNIQUE(f2,f4), KEY(f3(8))) ENGINE=RocksDB;
INSERT INTO t1 VALUES ('', 'a', 'foo', '2018-01-01 00:00:00') , ('bar', 'b', '', '2019-01-01 00:00:00');
SELECT * FROM t1 WHERE f4 = '2020-01-01 00:00:00' AND f3 < 'qux' ORDER BY f1;

INSTALL SONAME 'ha_rocksdb';
CREATE TABLE t1 (id INT, b INT, c VARCHAR(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin, KEY k (b, c)) ENGINE=RocksDB;
INSERT INTO t1 VALUES (1, 2, 'b'), (37, 3, '0');
SELECT id FROM t1 WHERE b IN (2, 3) AND c < 'A';
#CLI: no row; expected 37 (as with index_condition_pushdown=off)
#ERR: - (no error)
