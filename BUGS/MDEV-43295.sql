# Needs the partition plugin, and no files /tmp/opt_ctx_1.sql and /tmp/opt_ctx_2.sql, as INTO DUMPFILE does not overwrite a file
CREATE TABLE t1 (a INT NOT NULL, b INT, PRIMARY KEY (a)) ENGINE=MyISAM PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (10), PARTITION p1 VALUES LESS THAN MAXVALUE);
INSERT INTO t1 VALUES (20, 1);
SET optimizer_record_context= ON;
SELECT * FROM t1 PARTITION (p1) x JOIN t1 PARTITION (p0) y ON x.b = y.b;
SET optimizer_record_context= OFF;
SELECT context INTO DUMPFILE '/tmp/opt_ctx_1.sql' FROM information_schema.optimizer_context;
DROP TABLE t1;
SOURCE /tmp/opt_ctx_1.sql;
SET timestamp= DEFAULT;
DROP TABLE t1;

CREATE TABLE t1 (a INT NOT NULL, b INT, PRIMARY KEY (a)) PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (10), PARTITION p1 VALUES LESS THAN MAXVALUE);
INSERT INTO t1 SELECT seq, seq MOD 7 FROM seq_1_to_3000;
SET optimizer_record_context= ON;
EXPLAIN SELECT * FROM t1 PARTITION (p0) x JOIN t1 PARTITION (p1) y ON x.b = y.b;
SET optimizer_record_context= OFF;
SELECT context INTO DUMPFILE '/tmp/opt_ctx_2.sql' FROM information_schema.optimizer_context;
DROP TABLE t1;
SOURCE /tmp/opt_ctx_2.sql;
SET optimizer_replay_context= 'opt_context';
EXPLAIN SELECT * FROM t1 PARTITION (p0) x JOIN t1 PARTITION (p1) y ON x.b = y.b;
SET optimizer_replay_context= '';
SET timestamp= DEFAULT;
DROP TABLE t1;
#CLI: the EXPLAIN in record mode gives 9 rows for x; the EXPLAIN in replay mode gives 2991 rows for x
#ERR: - (no error)
