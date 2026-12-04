# Compare the times of the two SELECTs; ref bug report for MTR testcase
CREATE TABLE t1 (u CHAR(36) CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci NOT NULL PRIMARY KEY) ENGINE=InnoDB;
CREATE TABLE t2 (u VARCHAR(36) CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci NOT NULL PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t1 SELECT CONCAT('0192f3a4-7b2c-7', LEFT(MD5(seq), 3), '-', SUBSTR(MD5(seq), 4, 4), '-', SUBSTR(MD5(seq), 8, 12)) FROM seq_1_to_200000;
INSERT INTO t2 SELECT u FROM t1;
SELECT COUNT(*) FROM t1 a STRAIGHT_JOIN t1 b ON b.u = a.u;
SELECT COUNT(*) FROM t2 a STRAIGHT_JOIN t2 b ON b.u = a.u;
#CLI: the CHAR(36) join: 1 row in set (1.180 sec); the VARCHAR(36) join: 1 row in set (0.312 sec); expected about the same time
#ERR: - (no error)
