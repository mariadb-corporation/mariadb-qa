CREATE TABLE t1 (a INT NOT NULL, c VARCHAR(20)) ENGINE=Aria;
LOCK TABLES t1 WRITE;
INSERT INTO t1 SELECT 1, 'x';
INSERT INTO t1 VALUES (3, 'y');
UNLOCK TABLES;
SELECT COUNT(*) FROM t1 WHERE a = 3;
#CLI: 0; expected 1
#ERR: - (no error)

CREATE TABLE t1 (a INT NOT NULL, c VARCHAR(20), PRIMARY KEY (a), KEY (c)) ENGINE=Aria PARTITION BY HASH (a) PARTITIONS 2;
LOCK TABLES t1 WRITE;
INSERT INTO t1 SELECT 1, 'x';
INSERT INTO t1 VALUES (3, 'y');
UPDATE t1 SET a = a + 10;
#CLI: ERROR 126 (HY000): Got error '126 "Index is corrupted"' for './test/t1#P#p1.MAI'
#ERR: [ERROR] mariadbd: Got error '126 "Index is corrupted"' for './test/t1#P#p1.MAI'
#ERR: [ERROR] mariadbd: Index for table 't1' is corrupt; try to repair it
