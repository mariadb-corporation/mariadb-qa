# Needs the partition plugin.
CREATE TABLE t1 (a INT, s DATE, e DATE, PERIOD FOR p(s, e), UNIQUE (a, p WITHOUT OVERLAPS)) PARTITION BY HASH (a) PARTITIONS 2;
INSERT INTO t1 VALUES (1, '2020-01-01', '2020-12-31'), (2, '2020-01-01', '2020-12-31');
INSERT INTO t1 VALUES (1, '2020-06-01', '2020-07-01');
SELECT COUNT(*) FROM t1 WHERE a = 1;
#CLI: the second INSERT gives Query OK, 1 row affected; COUNT(*) 2; expected ERROR 1062 (23000): Duplicate entry '1-2020-07-01-2020-06-01' for key 'a', and 1
#ERR: - (no error)
