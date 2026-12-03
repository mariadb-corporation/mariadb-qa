CREATE TABLE t1 (a int);
INSERT INTO t1 VALUES (NULL),(NULL);
CREATE TABLE t2 (a int, b char(8), key(a)) PARTITION BY HASH(a) PARTITIONS 2;
INSERT INTO t2 VALUES (1,'foo'),(2,'bar');
SET JOIN_CACHE_LEVEL= 5, OPTIMIZER_SWITCH= 'mrr=on';
SELECT 1 FROM t1 LEFT JOIN t2 USING (a);

CREATE TABLE t1 (pk integer, a int, primary key (pk)) ENGINE=MyISAM;
INSERT INTO t1 VALUES (1,6),(2,8),(3,7),(4,3),(5,NULL);
CREATE TABLE t2 (pk integer, a int, key (a), primary key (pk)) ENGINE=MyISAM PARTITION BY key (pk) partitions 2;
INSERT INTO t2 VALUES (1,0),(2,10),(3,20),(4,8),(5,15),(6,1),(7,3),(8,9);
UPDATE t2 SET a = 9 WHERE a = 3;
SET optimizer_switch= 'mrr=on', join_cache_level= 5;
SELECT * FROM t1 LEFT JOIN t2 USING (a) WHERE t1.pk IN (0, 20, 15, 5);

CREATE TABLE t1 (a INT, b INT, KEY (a)) ENGINE=InnoDB PARTITION BY HASH (b) PARTITIONS 2;
INSERT INTO t1 VALUES (20, 4);
CREATE TABLE t2 (a INT, b INT) ENGINE=InnoDB;
INSERT INTO t2 VALUES (15, 1), (3, 1);
SET join_cache_level = 6;
SET optimizer_switch = 'mrr=off';
SELECT COUNT(*) FROM t1 FORCE INDEX (a) WHERE a IN (1, 5);
SET optimizer_switch = 'mrr=on';
SELECT * FROM t2 LEFT JOIN t1 FORCE INDEX (a) ON (t1.a = t2.a AND t1.b = t2.b AND t1.b > t2.b);
INSERT INTO t1 VALUES (1, 2);
SET optimizer_switch = 'mrr=off';
SELECT COUNT(*) FROM t1 FORCE INDEX (a) WHERE a IN (1, 5);
SET optimizer_switch = 'mrr=on';
SELECT * FROM t2 LEFT JOIN t1 FORCE INDEX (a) ON (t1.a = t2.a AND t1.b = t2.b AND t1.b > t2.b);
