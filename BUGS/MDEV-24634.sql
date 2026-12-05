create table t1 (a int) engine=myisam;
insert into t1 values (3), (7), (1);
create table t2 (b int) engine=myisam;
insert into t2 values (1), (2), (3), (4);
insert into t2 select * from t2;
insert into t2 select * from t2;
insert into t2 select * from t2;
insert into t2 select * from t2;
insert into t2 select * from t2;
insert into t2 select * from t2;
select * from t1 where ((select min(b), max(b) from t2 where b < 1) = (1, 2)) IS UNKNOWN;
drop table t1, t2;

CREATE TABLE t1 (a INT, b INT);
INSERT INTO t1 VALUES (1, NULL);
SELECT COUNT(*) FROM t1 WHERE ((a, b) = (1, 2)) IS NULL;
DROP TABLE t1;
#CLI: 0; expected 1 ((a, b) = (1, 2) is NULL)
#ERR: - (no error)

CREATE TABLE t1 (a INET6);
INSERT INTO t1 VALUES ('::1');
SELECT COUNT(*) FROM t1 WHERE (a = 'E') IS NULL;
DROP TABLE t1;
#CLI: 0; expected 1 (a = 'E' is NULL)
#ERR: - (no error)

CREATE TABLE t1 (a INT, b INT);
INSERT INTO t1 VALUES (1, 2);
SELECT COUNT(*) FROM t1 WHERE ((SELECT a, b FROM t1) = (1, 2)) IS NULL;
DROP TABLE t1;
#CLI: 1 on optimized builds; expected 0 ((SELECT a, b FROM t1) = (1, 2) is TRUE); debug builds assert
#ERR: - (no error)
