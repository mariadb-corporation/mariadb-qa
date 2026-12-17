CREATE TABLE t1 (a INT, b INT, KEY (a)) ENGINE=InnoDB;
INSERT INTO t1 SELECT IF(seq MOD 13 = 0, NULL, seq MOD 37), seq MOD 11 FROM seq_1_to_3000;
SELECT a FROM t1 WHERE b > (SELECT AVG(t2.b) FROM t1 t2 WHERE t2.a = t1.a) + 1000 ORDER BY a LIMIT 5;
SHOW STATUS LIKE 'Subquery_cache_hit';
#CLI: Subquery_cache_hit 0 on a fresh server; expected 2962, as CS 10.11.2 gives
#ERR: - (no error)
