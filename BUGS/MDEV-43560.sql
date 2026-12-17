# Requires a debug build: the key_cache_write_block_error fault point
CREATE TABLE t1 (a INT, KEY(a)) ENGINE=MyISAM;
INSERT INTO t1 VALUES (1);
SET SESSION debug_dbug='+d,key_cache_write_block_error';
INSERT INTO t1 SELECT seq FROM seq_2_to_11;
SET SESSION debug_dbug='';
SELECT COUNT(*) FROM t1 IGNORE INDEX(a) WHERE a > 0;
SELECT COUNT(*) FROM t1 FORCE INDEX(a) WHERE a > 0;
#CLI: 11 and 1; expected 11 and 11
#ERR: - (no error)
