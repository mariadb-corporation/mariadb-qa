CREATE TABLE t1 (a VARCHAR(10) COLLATE utf8mb4_bin, KEY (a));
INSERT INTO t1 VALUES ('x'), ('y'), ('z');
CREATE TABLE t2 (b VARCHAR(10) COLLATE utf8mb4_general_ci, KEY (b));
INSERT INTO t2 VALUES ('X'), ('x');
SELECT COUNT(*) FROM t1 WHERE a IN (SELECT b FROM t2);
DROP TABLE t1, t2;
#CLI: 0; expected 1 (the row 'x')
#ERR: - (no error)
