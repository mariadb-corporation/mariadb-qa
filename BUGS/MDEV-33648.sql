CREATE TABLE t1 (a ENUM('a'), b DATE, c INT, KEY(b)) ENGINE=InnoDB;
INSERT IGNORE INTO t1 VALUES ('','0000-00-00',0);
SELECT COUNT(*) FROM t1 WHERE b IN ((SELECT a FROM t1 GROUP BY c), (SELECT a FROM t1 GROUP BY c));
#CLI: 0; expected 1
#ERR: - (no error)

CREATE TABLE t1 (id INT, ts TIMESTAMP NULL, KEY (ts));
INSERT INTO t1 VALUES (1,'0000-00-00 00:00:00'),(2,'2020-01-01 10:00:00'),(3,'2021-01-01 10:00:00');
SELECT COUNT(*) FROM t1 FORCE INDEX (ts) WHERE ts = 'x';
#CLI: 0; expected 1 (as with IGNORE INDEX (ts))
#ERR: - (no error)

CREATE TABLE t1 (id INT, d DATE, KEY (d));
INSERT INTO t1 VALUES (1,'0000-00-00'),(2,'2020-01-01'),(3,'2000-01-01');
SELECT COUNT(*) FROM t1 FORCE INDEX (d) WHERE d IN ('2000', '2020-01-01');
#CLI: 1; expected 2 (as with IGNORE INDEX (d))
#ERR: - (no error)

CREATE TABLE t1 (id INT, tm TIME, KEY (tm));
INSERT INTO t1 VALUES (1,'00:00:00'),(2,'10:00:00'),(3,'11:00:00');
SELECT COUNT(*) FROM t1 FORCE INDEX (tm) WHERE tm IN (b'1', '10:00:00');
#CLI: 1; expected 2 (as with IGNORE INDEX (tm))
#ERR: - (no error)

CREATE TABLE t1 (id INT, tm TIME, KEY (tm));
INSERT INTO t1 VALUES (1,'00:00:00'),(2,'01:00:00'),(3,'02:00:00');
SELECT COUNT(*) FROM t1 FORCE INDEX (tm) WHERE tm = 20010101010000e0;
#CLI: 0; expected 1 (as with IGNORE INDEX (tm))
#ERR: - (no error)

SET timestamp= UNIX_TIMESTAMP('2001-01-01 10:20:30');
CREATE TABLE t1 (a TIME, KEY (a));
INSERT INTO t1 VALUES ('10:20:30'),('11:00:00');
SELECT a FROM t1 WHERE a <=> NOW();
SELECT a FROM t1 WHERE a IN ('2001-01-01 10:20:30', '2001-01-01 11:00:00');
DELETE FROM t1 WHERE a = NOW();
SELECT COUNT(*) FROM t1;
#CLI: a <=> NOW() and the IN list give no rows; expected 10:20:30, and 10:20:30 and 11:00:00. After the DELETE, COUNT(*) gives 2; expected 1
#ERR: - (no error)

CREATE TABLE t1 (c TIME) PARTITION BY RANGE COLUMNS (c) (PARTITION p0 VALUES LESS THAN ('00:00:01'), PARTITION p1 VALUES LESS THAN (MAXVALUE));
INSERT INTO t1 VALUES ('00:00:00'), ('00:00:01');
SELECT COUNT(*) FROM t1 WHERE c IN ('', '00:00:01');
#CLI: 1; expected 2 (as without partitioning)
#ERR: - (no error)

CREATE TABLE t1 (d DATE, KEY (d));
INSERT INTO t1 VALUES ('2001-06-15'),('2001-06-16');
SELECT COUNT(*) FROM t1 WHERE d = 20010615.5e0;
SELECT COUNT(*) FROM t1 IGNORE INDEX (d) WHERE d = 20010615.5e0;
#CLI: 0, 1; expected 1 for both, as d = 20010615.5e0 is 1 for 2001-06-15 in the select list
#ERR: - (no error)
