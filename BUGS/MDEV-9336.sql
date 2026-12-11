SET sql_mode='';
CREATE TABLE t1 (a DOUBLE);
INSERT INTO t1 VALUES (0.999e19);
CREATE TABLE t2 (a TIME);
INSERT INTO t2 SELECT a FROM t1;
ALTER TABLE t1 MODIFY a TIME;
SELECT t1.a AS altered, t2.a AS inserted FROM t1, t2;
#CLI: altered 00:00:00, inserted 838:59:59; expected 838:59:59 for both
#ERR: - (no error)
