# Run the last SELECT once alone and then on 16 connections at once, and compare the times; ref bug report for MTR testcase
CREATE TABLE t1 (a INT NOT NULL, b VARCHAR(100) NOT NULL) ENGINE=MyISAM;
INSERT INTO t1 SELECT seq, CONCAT('row', seq) FROM seq_1_to_200000;
SET GLOBAL tmp_memory_table_size= 16384, max_heap_table_size= 16384;
SET SESSION tmp_memory_table_size= 16384, max_heap_table_size= 16384;
SELECT COUNT(*) FROM (SELECT a, b FROM t1 GROUP BY a, b) dt;
#CLI: 1 row in set (2.141 sec) alone; on 16 connections at once all 16 are done after 25.4 to 25.9 sec, 12 times as long; expected less than 4 times as long
#ERR: - (no error)
