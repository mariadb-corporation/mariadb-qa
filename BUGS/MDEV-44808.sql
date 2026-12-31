CREATE TABLE t (c1 INT,c2 INT,KEY(c1),KEY(c2));
INSERT INTO t SELECT seq,20001-seq FROM seq_1_to_20000;
SET sort_buffer_size=1024,max_tmp_session_space_usage=65536;
UPDATE t FORCE INDEX(c1,c2) SET c1=0 WHERE c1>0 OR c2>0;
SELECT t.* FROM seq_5_to_6 JOIN t ON t.c1=seq;
