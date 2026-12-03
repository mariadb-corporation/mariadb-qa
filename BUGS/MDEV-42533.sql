CREATE TABLE t1 (y YEAR);
INSERT INTO t1 VALUES (2005),(2020),(1999);
SET in_predicate_conversion_threshold=2;
SELECT COUNT(*) FROM t1 WHERE y IN (5, 20, 99);
#CLI: 0; expected 3
#ERR: - (no error)

CREATE TABLE t1 (y YEAR);
INSERT INTO t1 VALUES (2005),(2020),(1999);
CREATE TABLE t2 (b BIGINT, KEY (b));
INSERT INTO t2 VALUES (5),(2005),(7),(8);
SELECT t2.b FROM t1 JOIN t2 ON t2.b = t1.y WHERE t1.y = 5;
#CLI: 5; expected 2005
#ERR: - (no error)
