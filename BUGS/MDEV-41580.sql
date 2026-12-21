CREATE TABLE t1 (a INT, b TEXT, c INT, d INT, KEY (c, d), FULLTEXT (b)) ENGINE=InnoDB PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (100), PARTITION p1 VALUES LESS THAN MAXVALUE);
INSERT INTO t1 VALUES (1, 'apple banana', 1, 1), (2, 'cherry', 2, 2), (200, 'cherry apple', 1, 3), (201, 'melon', 2, 4);
SELECT a FROM t1 WHERE MATCH(b) AGAINST ('apple') ORDER BY a;
SELECT COUNT(b) FROM t1 WHERE c = 1 AND d > 0;
#CLI: optimized builds (11.8 and later): 4; expected 2. Debug builds assert on the full-text SELECT.
#ERR: - (no error on optimized builds)
