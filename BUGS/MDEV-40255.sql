CREATE TABLE t0 (c0 DATE);
INSERT INTO t0 VALUES ('1721-02-08');
CREATE VIEW v0 AS SELECT c0 AS vc_1 FROM t0 UNION SELECT c0 AS vc_1 FROM t0;
SELECT vc_1 FROM v0 WHERE YEAR(vc_1) < 2000;
#CLI: empty set; expected 1 row (1721-02-08). Debug builds crash with an assertion
#ERR: - (no error)

CREATE TABLE t1 (a DATETIME, KEY (a));
INSERT INTO t1 VALUES ('2000-01-01 00:00:00'), ('1900-06-01 00:00:00');
SELECT COUNT(*) FROM t1 JOIN (SELECT a AS x FROM t1 GROUP BY a) dt ON dt.x = t1.a WHERE YEAR(t1.a) <= 1901;
#CLI: 0; expected 1. Debug builds crash with an assertion
#ERR: - (no error)
