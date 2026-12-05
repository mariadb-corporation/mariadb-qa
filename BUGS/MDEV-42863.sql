CREATE TABLE t1 (a INT, b INT, KEY (a, b)) ENGINE=MyISAM;
INSERT INTO t1 SELECT 1, seq FROM seq_1_to_100;
SELECT MAX(b) FROM t1 WHERE (b > 4) IS FALSE GROUP BY a;
#CLI: empty set; expected one row, 4
#ERR: - (no error)
