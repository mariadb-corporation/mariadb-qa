CREATE TABLE t1 (y YEAR);
INSERT INTO t1 VALUES (1901),(2020);
CREATE TABLE t2 (d DATE, KEY (d));
INSERT INTO t2 VALUES ('1901-00-00'),('2020-00-00'),('2020-01-01');
SELECT COUNT(*) FROM t1 STRAIGHT_JOIN t2 FORCE INDEX (d) ON t2.d = t1.y;
#CLI: 0; expected 2 (as with IGNORE INDEX (d))
#ERR: - (no error)

CREATE TABLE t1 (y YEAR);
INSERT INTO t1 VALUES (1901),(2020);
CREATE TABLE t2 (t TIME);
INSERT INTO t2 VALUES ('00:00:00'),('00:20:20');
SET join_cache_level=3;
SELECT COUNT(*) FROM t1 STRAIGHT_JOIN t2 ON t2.t = t1.y;
#CLI: 0; expected 2 (as with the default join_cache_level)
#ERR: - (no error)

CREATE TABLE t1 (a INT PRIMARY KEY, y YEAR);
INSERT INTO t1 VALUES (1,2020);
CREATE TABLE t2 (t TIME, KEY (t));
INSERT INTO t2 VALUES ('00:00:00'),('00:10:00'),('00:20:20'),('00:30:00');
SELECT COUNT(*) FROM t1 JOIN t2 FORCE INDEX (t) ON t2.t > t1.y WHERE t1.a = 1;
#CLI: 1; expected 3 (as with IGNORE INDEX (t))
#ERR: - (no error)
