CREATE TABLE t1 (a INT) ENGINE=MyISAM PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (10));
CREATE TABLE t2 (a INT) ENGINE=MyISAM;
INSERT INTO t2 VALUES (15);
ANALYZE TABLE t2 PERSISTENT FOR ALL;
CREATE TRIGGER tr1 BEFORE INSERT ON t2 FOR EACH ROW SET NEW.a= NEW.a + 100;
ALTER TABLE t1 CONVERT TABLE t2 TO PARTITION p1 VALUES LESS THAN (20);
SELECT COUNT(*) FROM mysql.table_stats WHERE db_name = 'test' AND table_name = 't2';
CREATE TABLE t2 (a INT) ENGINE=MyISAM;
INSERT INTO t2 VALUES (1);
SELECT a FROM t2;
#CLI: 1 from the first SELECT (the statistics of the old t2 stay); expected 0. 101 from the second SELECT (the trigger of the old t2 runs on the new t2); expected 1
#ERR: - (no error)
