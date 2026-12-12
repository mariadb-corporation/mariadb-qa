CREATE TABLE t1 (a DECIMAL(10,2));
CREATE TABLE t2 (b VARCHAR(10), KEY (b));
INSERT INTO t1 SELECT seq FROM seq_1_to_100;
INSERT INTO t2 SELECT seq FROM seq_1_to_100;
FLUSH STATUS;
SELECT COUNT(*) FROM t1, t2 WHERE t1.a = t2.b;
SHOW SESSION STATUS LIKE 'Handler_read_rnd_next';
#CLI: Handler_read_rnd_next 10201; expected about 200 (202 with IGNORE INDEX (b)), EXPLAIN shows Range checked for each record on t2
#ERR: - (no error)
