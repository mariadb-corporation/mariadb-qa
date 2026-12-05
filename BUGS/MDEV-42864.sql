# mysqld options required for replay: --max_allowed_packet=1073741824
CREATE TABLE t1 (k INT, b LONGBLOB) ENGINE=MyISAM;
INSERT INTO t1 SELECT seq, REPEAT(CHAR(64 + seq), 104857600) FROM seq_1_to_45;
CREATE TABLE t2 (k INT) ENGINE=MyISAM;
INSERT INTO t2 SELECT seq FROM seq_1_to_45;
SET SESSION join_buffer_size= 6442450944, join_buffer_space_limit= 12884901888, join_cache_level= 3;
SELECT STRAIGHT_JOIN COUNT(*), SUM(ASCII(t1.b) - 64 = t2.k) FROM t1 JOIN t2 ON t1.k = t2.k;
#CLI: no result: the query runs at 100% CPU and does not end, and KILL QUERY does not stop it; expected 45, 45
#ERR: - (no error)

CREATE TABLE t1 (k INT, b LONGBLOB) ENGINE=MyISAM;
INSERT INTO t1 SELECT seq, REPEAT(CHAR(64 + seq), 104857600) FROM seq_1_to_45;
CREATE TABLE t2 (k INT) ENGINE=MyISAM;
INSERT INTO t2 SELECT seq FROM seq_1_to_45;
CREATE TABLE t3 (k INT) ENGINE=MyISAM;
INSERT INTO t3 SELECT seq FROM seq_1_to_45;
SET SESSION join_buffer_size= 6442450944, join_buffer_space_limit= 12884901888, join_cache_level= 2;
SELECT STRAIGHT_JOIN COUNT(*), SUM(ASCII(t1.b) - 64 = t3.k) FROM t1 JOIN t2 ON t1.k = t2.k JOIN t3 ON t2.k = t3.k;
#CLI: 41, 41; expected 45, 45
#ERR: - (no error)
