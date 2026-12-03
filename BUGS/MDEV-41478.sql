SET NAMES utf8mb4;
CREATE TABLE t1 (a CHAR(10) COLLATE utf8mb4_unicode_nopad_ci, PRIMARY KEY (a)) ENGINE=InnoDB PARTITION BY KEY (a) PARTITIONS 8;
INSERT IGNORE INTO t1 VALUES ('a'),('ä'),('ａ');
SELECT COUNT(*) FROM t1;
#CLI: 3; expected 1
#ERR: - (no error)

SET NAMES utf8mb4;
CREATE TABLE t2 (a CHAR(10) COLLATE utf8mb4_unicode_nopad_ci) PARTITION BY KEY (a) PARTITIONS 8;
INSERT INTO t2 VALUES ('a'),('ä'),('ａ');
SELECT COUNT(*) FROM t2 WHERE a='ä';
#CLI: 1; expected 3
#ERR: - (no error)

SET NAMES utf8mb4;
CREATE TABLE t3 (a CHAR(10) COLLATE utf8mb4_unicode_nopad_ci, UNIQUE (a) USING HASH);
INSERT IGNORE INTO t3 VALUES ('a'),('ä'),('ａ');
SELECT COUNT(*) FROM t3;
#CLI: 3; expected 1
#ERR: - (no error)

SET NAMES utf8mb4;
CREATE TABLE t1 (a CHAR(10) COLLATE utf8mb4_unicode_nopad_ci, UNIQUE (a) USING HASH) ENGINE=InnoDB;
INSERT IGNORE INTO t1 VALUES ('a'),('ä'),('ａ');
SELECT COUNT(*) FROM t1;
#CLI: 3; expected 1
#ERR: - (no error)

SET NAMES utf8mb4;
CREATE TABLE t1 (c CHAR(4) COLLATE utf8mb4_unicode_nopad_ci);
INSERT INTO t1 VALUES ('a'),('ä');
SET join_cache_level=3;
SELECT COUNT(*) FROM t1 STRAIGHT_JOIN t1 t2 ON t2.c = t1.c;
#CLI: 2; expected 4 (as with the default join_cache_level)
#ERR: - (no error)

SET NAMES utf8mb4;
CREATE TABLE t1 (c CHAR(4) COLLATE utf8mb4_unicode_nopad_ci, b BLOB);
INSERT INTO t1 VALUES ('a','x'),('ä','x');
SELECT COUNT(*) FROM (SELECT c, b FROM t1 GROUP BY c, b) d;
#CLI: 2; expected 1 (as with GROUP BY c)
#ERR: - (no error)
