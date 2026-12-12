CREATE TABLE t (c VARCHAR(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_as_cs, n INT);
INSERT INTO t VALUES ('a',1),('A',1);
SELECT DISTINCT c FROM t GROUP BY c, n;
#CLI: one row, a, and warning 4202 (2 values were longer than max_sort_length); expected two rows, a and A
#ERR: - (no error)

SET NAMES utf8mb4;
CREATE TABLE t1 (a VARCHAR(4) CHARACTER SET latin1 COLLATE latin1_german2_ci, b INT);
INSERT INTO t1 VALUES ('ääab',1),('ääac',1);
SELECT DISTINCT a FROM t1 GROUP BY a, b;
#CLI: one row, ääab, and warning 4202 (2 values were longer than max_sort_length); expected two rows, ääab and ääac
#ERR: - (no error)
