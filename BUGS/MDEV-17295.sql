SET use_stat_tables=NEVER;
SET GLOBAL innodb_stats_method=nulls_ignored;
CREATE TABLE t1 (a INT, KEY(a)) ENGINE=InnoDB;
INSERT INTO t1 SELECT seq MOD 50 FROM seq_1_to_200000;
ANALYZE TABLE t1;
SHOW INDEX FROM t1;
#CLI: Cardinality 200335; expected about 50
#ERR: - (no error)
