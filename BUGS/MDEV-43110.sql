SET sql_mode='';
CREATE TABLE t1 (a VARCHAR(10));
INSERT INTO t1 VALUES ('1.5');
CREATE TABLE t2 (a INT);
INSERT INTO t2 SELECT a FROM t1;
ALTER TABLE t1 MODIFY a INT;
SELECT t1.a AS altered, t2.a AS inserted FROM t1, t2;
#CLI: altered 1, inserted 2; expected 2 for both
#ERR: - (no error)
