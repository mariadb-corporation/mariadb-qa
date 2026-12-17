CREATE TABLE t1 (a INT, b BIGINT);
INSERT INTO t1 VALUES (101,101),(600,600);
SELECT COUNT(*) FROM t1 WHERE a >= DATE'1900-05-31';
SELECT COUNT(*) FROM t1 WHERE b >= DATE'1900-05-31';
#CLI: 2 through the INT column a and 0 through the BIGINT column b; expected the same count for both (2, as CS 11.8 and later give)
#ERR: - (no error)
