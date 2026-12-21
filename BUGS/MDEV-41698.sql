SET NAMES utf8mb4;
CREATE TABLE t1 (a VARCHAR(1) COLLATE utf8mb4_unicode_ci, KEY (a));
INSERT INTO t1 VALUES ('ß'), ('s'), ('x');
SELECT COUNT(*) FROM t1 WHERE a = 'ss';
#CLI: 0; expected 1
#ERR: - (no error)

SET NAMES utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;
CREATE TABLE t1 (a VARCHAR(5) COLLATE utf8mb4_uca1400_ai_ci, KEY (a));
INSERT INTO t1 VALUES ('Smith'), ('Jones');
SELECT COUNT(*) FROM t1 WHERE a = CONCAT('Smi', _utf8mb4 X'C2AD', 'th');
#CLI: 0; expected 1
#ERR: - (no error)

SET NAMES utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;
CREATE TABLE t1 (a VARCHAR(10) COLLATE utf8mb4_uca1400_ai_ci);
INSERT INTO t1 VALUES ('ss');
SET in_predicate_conversion_threshold= 2;
SELECT COUNT(*) FROM t1 WHERE a IN ('ß', 'e');
#CLI: 0; expected 1
#ERR: - (no error)
