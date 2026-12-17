CREATE TABLE t1 (c VARCHAR(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci) ENGINE=InnoDB;
INSERT INTO t1 SELECT CHAR(65 + (seq % 26) + 32 * (seq % 2)) FROM seq_1_to_2000;
SET histogram_type=JSON_HB, histogram_size=20;
ANALYZE TABLE t1 PERSISTENT FOR ALL;
ALTER TABLE t1 MODIFY c VARCHAR(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
SET use_stat_tables=PREFERABLY, optimizer_use_condition_selectivity=4;
SELECT COUNT(*) FROM t1 WHERE c BETWEEN 'D' AND 'f';
