CREATE TABLE t1 (c1 TINYINT);
INSERT INTO t1 VALUES(21),(NULL);
CREATE TABLE t2 (c1 INT);
INSERT INTO t2 VALUES(1),(2),(3),(9999);
SELECT * FROM t2 WHERE c1 NOT IN (SELECT c1 FROM t1);
#CLI: returns 1 row (9999); expected 0 rows
#ERR: - (no error)

CREATE TABLE t1 (c1 TINYINT, c2 TINYINT);
INSERT INTO t1 VALUES(21,21),(NULL,NULL);
CREATE TABLE t2 (c1 INT, c2 INT);
INSERT INTO t2 VALUES(1,1),(2,2),(3,3),(9999,9999);
SELECT * FROM t2 WHERE (c1,c2) NOT IN (SELECT c1,c2 FROM t1);
#CLI: returns 1 row (9999,9999); expected 0 rows
#ERR: - (no error)

CREATE TABLE t1 (a INT, KEY(a));
INSERT INTO t1 VALUES (1),(NULL);
CREATE TABLE t2 (a DECIMAL(2,1));
INSERT INTO t2 VALUES (1.5);
SELECT * FROM t2 WHERE a NOT IN (SELECT a FROM t1);
#CLI: returns 1 row (1.5); expected 0 rows
#ERR: - (no error)

CREATE TABLE t1 (a DATE, KEY(a));
INSERT INTO t1 VALUES ('2001-01-01'),(NULL);
CREATE TABLE t2 (a INT);
INSERT INTO t2 VALUES (5);
SELECT * FROM t2 WHERE a NOT IN (SELECT a FROM t1);
#CLI: returns 1 row (5); expected 0 rows
#ERR: - (no error)

CREATE TABLE t1 (a TINYINT, KEY (a));
INSERT INTO t1 VALUES (1), (NULL);
CREATE TABLE t2 (x INT);
INSERT INTO t2 VALUES (300);
SELECT x IN (SELECT a FROM t1) FROM t2;
SET optimizer_switch='in_to_exists=off';
SELECT x IN (SELECT a FROM t1) FROM t2;
#CLI: 0 and 0; expected NULL and NULL (the first gives NULL with IGNORE INDEX (a))
#ERR: - (no error)
