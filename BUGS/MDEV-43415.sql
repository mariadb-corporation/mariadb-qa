# Needs a primary and a replica with binlog_format=ROW; run the ALTER TABLE on the replica only
CREATE TABLE t1 (a INT) PARTITION BY HASH (a) PARTITIONS 2;
ALTER TABLE t1 ENGINE=BLACKHOLE;
INSERT INTO t1 VALUES (1);
UPDATE t1 SET a= 3;
