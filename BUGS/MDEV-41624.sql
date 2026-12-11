CREATE TABLE t (v VARCHAR(20), KEY(v)) ENGINE=InnoDB CHARACTER SET=latin1 COLLATE=latin1_swedish_ci;
INSERT INTO t VALUES ('a '), ('a');
SELECT DISTINCT v FROM t WHERE v LIKE 'a';
DROP TABLE t;
#CLI: empty set; expected one row 'a' (as with IGNORE INDEX(v))
#ERR: - (no error)

CREATE TABLE t (v VARCHAR(20), KEY(v));
INSERT INTO t VALUES ('a '), ('a');
SELECT DISTINCT v FROM t WHERE v LIKE 'a';
DROP TABLE t;
#CLI: empty set; expected one row 'a'
#ERR: - (no error)

CREATE TABLE t (v VARCHAR(20), w INT, KEY(v,w));
INSERT INTO t VALUES ('a ',1);
INSERT INTO t SELECT 'a ', seq FROM seq_1_to_3;
INSERT INTO t SELECT 'a',  seq FROM seq_1_to_3;
ANALYZE TABLE t;
SELECT DISTINCT v FROM t WHERE v LIKE 'a';
DROP TABLE t;
#CLI: empty set; expected one row 'a'
#ERR: - (no error)

CREATE TABLE t1 (c VARCHAR(10) COLLATE utf8mb4_general_ci, KEY (c));
INSERT INTO t1 VALUES ('A'), ('a'), ('B'), ('C');
SELECT COUNT(DISTINCT c) FROM t1 WHERE c COLLATE utf8mb4_bin = 'a';
DROP TABLE t1;
#CLI: 0; expected 1 (as with IGNORE INDEX (c))
#ERR: - (no error)

CREATE TABLE t1 (a VARCHAR(10) CHARACTER SET latin1, KEY (a)) ENGINE=MyISAM;
INSERT INTO t1 VALUES ('a'),('a '),('b'),('c');
INSERT INTO t1 SELECT a FROM t1;
INSERT INTO t1 SELECT a FROM t1;
INSERT INTO t1 SELECT a FROM t1;
INSERT INTO t1 SELECT a FROM t1;
INSERT INTO t1 SELECT a FROM t1;
SELECT COUNT(DISTINCT a) FROM t1 WHERE a LIKE 'a_';
#CLI: 0; expected 1 (as with IGNORE INDEX (a))
#ERR: - (no error)
