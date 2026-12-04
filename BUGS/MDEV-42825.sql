CREATE TABLE t1 (c VARCHAR(10) COLLATE utf8mb4_bin, KEY (c));
INSERT INTO t1 VALUES ('a'),('a\tb');
SELECT COUNT(*) FROM t1 WHERE c LIKE 'a%';
SELECT COUNT(*) FROM t1 IGNORE INDEX (c) WHERE c LIKE 'a%';
#CLI: 1, then 2; expected 2 and 2
#ERR: - (no error)

CREATE TABLE t1 (c VARCHAR(10) COLLATE utf8mb4_bin, KEY (c));
INSERT INTO t1 VALUES ('a'),('a\tb');
DELETE FROM t1 WHERE c LIKE 'a%';
SELECT HEX(c) FROM t1;
#CLI: 610962; expected no rows
#ERR: - (no error)
