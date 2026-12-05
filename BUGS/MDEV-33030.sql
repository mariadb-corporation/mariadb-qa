# Needs the partition plugin and InnoDB.
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (10));
INSERT INTO t1 VALUES (1), (2), (3);
SELECT * FROM t1 WHERE a = 20;
DELETE FROM t1 ORDER BY a LIMIT 1;
SELECT COUNT(*) FROM t1;
#CLI: the DELETE gives Query OK, 0 rows affected; COUNT(*) 3; expected 1 row affected, and 2
#ERR: - (no error)

CREATE TABLE t1 (a INT PRIMARY KEY, c INT) ENGINE=InnoDB PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (10), PARTITION p1 VALUES LESS THAN (20));
INSERT INTO t1 VALUES (1, 1), (2, 1), (3, 1);
SELECT * FROM t1 WHERE a = 30;
UPDATE t1 SET a = a + 5;
SELECT a FROM t1;
#CLI: the UPDATE gives Query OK, 0 rows affected, and the SELECT gives 1, 2, 3; expected 3 rows affected, and 6, 7, 8
#ERR: - (no error)

CREATE TABLE t1 (id INT PRIMARY KEY, b INT) ENGINE=InnoDB WITH SYSTEM VERSIONING PARTITION BY SYSTEM_TIME INTERVAL 1 DAY;
INSERT INTO t1 VALUES (1, 1), (2, 2);
SELECT id FROM t1 WHERE row_end < '2001-01-01';
UPDATE t1 SET b = b + 10;
SELECT id, b FROM t1;
#CLI: the UPDATE gives Query OK, 0 rows affected, and the SELECT gives (1, 1), (2, 2); expected 2 rows affected, and (1, 11), (2, 12)
#ERR: - (no error)
