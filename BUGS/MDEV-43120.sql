CREATE TABLE t1 (a TEXT);
INSERT INTO t1 VALUES (REPEAT('x',256));
CREATE TABLE t2 (a TINYTEXT);
INSERT INTO t2 SELECT a FROM t1;
SELECT LENGTH(a) FROM t2;
#CLI: 0; expected ERROR 1406 (22001): Data too long for column 'a' at row 1
#ERR: - (no error)
