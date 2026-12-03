create table t10 (a datetime, b int);
insert into t10 select date_add('2020-01-01', interval seq day), seq from seq_1_to_10;
insert into t10 values (NULL, NULL);
create table t20 select * from t10;
select * from t10, t20 where t10.a <=> t20.a;
set join_cache_level=6;
select * from t10, t20 where t10.a <=> t20.a;
#CLI: 10 rows with join_cache_level=6, the NULL row is missing; expected 11, as with the default join_cache_level
#ERR: - (no error)

CREATE TABLE t1 (a DECIMAL(10,2), i INT, d DATE, t TIME);
INSERT INTO t1 VALUES (NULL,NULL,NULL,NULL),(1,1,'2000-01-01','10:00:00');
CREATE TABLE t2 (b DECIMAL(10,2), dt DATETIME, dt3 DATETIME(3), t3 TIME(3));
INSERT INTO t2 VALUES (NULL,NULL,NULL,NULL),(2,'2001-01-01 00:00:00','2001-01-01 00:00:00','11:00:00');
SET join_cache_level=3;
SELECT COUNT(*) FROM t1 STRAIGHT_JOIN t2 WHERE t1.a <=> t2.b;
SELECT COUNT(*) FROM t1 STRAIGHT_JOIN t2 WHERE t1.i <=> t2.b;
SELECT COUNT(*) FROM t1 STRAIGHT_JOIN t2 WHERE t1.d <=> t2.dt;
SELECT COUNT(*) FROM t1 STRAIGHT_JOIN t2 WHERE t2.dt3 <=> t1.d;
SELECT COUNT(*) FROM t1 STRAIGHT_JOIN t2 WHERE t1.t <=> t2.t3;
#CLI: 0, 0, 0, 0 and 0; expected 1 each, as with the default join_cache_level
#ERR: - (no error)
