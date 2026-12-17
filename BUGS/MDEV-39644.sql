CREATE TABLE t1 (a INT, b INT, KEY (b)) ENGINE=InnoDB PARTITION BY HASH (a) PARTITIONS 2;
INSERT INTO t1 VALUES (1,2000);
SELECT a FROM t1 WHERE b > 1999 ORDER BY b DESC;
#CLI: 1; builds before the fix give an empty set
#ERR: - (no error)
