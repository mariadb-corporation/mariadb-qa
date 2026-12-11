CREATE TABLE t1 (a INT, KEY(a)) ENGINE=InnoDB;
INSERT INTO t1 SELECT IF(seq MOD 10, 0, seq) FROM seq_0_to_9999;
CREATE TABLE t2 (b INT) ENGINE=InnoDB;
INSERT INTO t2 SELECT seq FROM seq_0_to_29;
ANALYZE TABLE t1, t2;
SELECT d.a FROM (SELECT a FROM t1 GROUP BY a) d WHERE d.a IN (SELECT b FROM t2);
#CLI: 0; expected 0, 10, 20
#ERR: - (no error)

CREATE TABLE t1 (a INT PRIMARY KEY, c TEXT) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1, 'x'), (2, 'y');
CREATE TABLE t2 (b INT) ENGINE=InnoDB;
INSERT INTO t2 VALUES (1), (2);
SELECT COUNT(*) FROM (SELECT a, MIN(c) FROM t1 GROUP BY a) dt WHERE dt.a IN (SELECT b FROM t2);
#CLI: 1; expected 2 (as with optimizer_switch='split_materialized=off')
#ERR: - (no error)
