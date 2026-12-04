create table t1 (id serial, t time);
insert into t1 (t) values ('12:30:00');
select * from t1 where t = '2000-01-01 12:30:00';
#CLI: Empty set; expected the row 12:30:00
#ERR: - (no error)

SET timestamp= UNIX_TIMESTAMP('2001-01-01 00:00:00');
CREATE TABLE t1 (a TIME);
INSERT INTO t1 VALUES ('10:20:30'),('34:20:30');
CREATE TABLE t2 SELECT * FROM t1;
SELECT a FROM t1 WHERE a = '2001-01-02 10:20:30';
DELETE FROM t1 WHERE a = '2001-01-02 10:20:30';
SELECT a FROM t1;
DELETE t2 FROM t2 WHERE a = '2001-01-02 10:20:30';
SELECT a FROM t2;
#CLI: the first SELECT gives 34:20:30; expected 10:20:30. DELETE FROM t1 leaves 34:20:30, while DELETE t2 FROM t2 leaves 10:20:30; expected 34:20:30 for both
#ERR: - (no error)
