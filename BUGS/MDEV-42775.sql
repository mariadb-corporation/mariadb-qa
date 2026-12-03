# mysqld options required for replay: --plugin-load-add=ha_rocksdb.so
# Requires /tmp/t1.txt with 4293918720 zero bytes and one byte 'b': truncate -s 4293918720 /tmp/t1.txt; printf b >> /tmp/t1.txt
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/t1.txt' INTO TABLE t1 CHARACTER SET binary (@b) SET a=1;
CREATE TABLE t2 (a LONGBLOB, b LONGBLOB) ENGINE=RocksDB;
INSERT INTO t2 VALUES (REPEAT('a',1048576),@b);
SELECT LENGTH(a), LENGTH(b) FROM t2;
#CLI: ERROR 1296 (HY000): Got error 505 'Found data corruption.' from ROCKSDB (optimized build; a debug build asserts on the INSERT); expected 1048576 and 4293918721, or an error on the INSERT
#ERR: - (no error)
