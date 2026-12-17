SET time_zone='+00:00';
CREATE TABLE t1 (a INT PRIMARY KEY, b DATETIME, c BIGINT AS (UNIX_TIMESTAMP(b)) VIRTUAL, KEY (c)) ENGINE=InnoDB;
INSERT INTO t1 (a, b) VALUES (1,'2001-06-15 10:20:30');
SET time_zone='+10:00';
SELECT COUNT(*) FROM t1 FORCE INDEX (c) WHERE c = 992600430;
SELECT COUNT(*) FROM t1 IGNORE INDEX (c) WHERE c = 992600430;
CHECK TABLE t1 EXTENDED;
#CLI: 1 through the key and 0 without it; expected the same count twice. CHECK TABLE gives "Index 'c' contains 0 entries, should be 1." and Corrupt
#ERR: [ERROR] InnoDB: Flagged corruption of `c` in table `test`.`t1` in CHECK TABLE; Wrong count
