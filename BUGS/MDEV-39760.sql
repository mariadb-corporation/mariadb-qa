CREATE TABLE t0 (c0 DOUBLE);
INSERT INTO t0 VALUES (1);
SELECT c0 FROM t0 WHERE ((! (c0 LIKE c0)) NOT IN ((c0 LIKE c0)));
DROP TABLE t0;
#CLI: Empty set; expected one row, 1
#ERR: - (no error)

CREATE TABLE t1 (a VARCHAR(10) NOT NULL, b VARCHAR(10) NOT NULL);
INSERT INTO t1 VALUES ('a%','a!%'),('a!','a!%');
SELECT COUNT(*) FROM t1 WHERE (a NOT LIKE b) = (a LIKE b);
SELECT COUNT(*) FROM t1 WHERE (a LIKE b ESCAPE '!') <> (a LIKE b);
SELECT a, a NOT LIKE b AS c FROM t1 ORDER BY a LIKE b;
DROP TABLE t1;
#CLI: 2, 0, and the rows a! then a%; expected 0, 2, and the rows a% then a!
#ERR: - (no error)
