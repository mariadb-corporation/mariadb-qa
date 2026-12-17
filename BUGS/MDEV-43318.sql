SET NAMES utf8mb4;
CREATE OR REPLACE TABLE t1 (c VARCHAR(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_cs);
INSERT INTO t1 VALUES ('são paulo'), ('São Paulo'), ('SÃO PAULO');
SELECT c, c = 'sao paulo' AS eq1, c = 'Sao Paulo' AS eq2, c = 'SAO PAULO' AS eq3 FROM t1;
SELECT 'áb' = 'ab' COLLATE utf8mb4_uca1400_ai_cs AS ab, 'áB' = 'aB' COLLATE utf8mb4_uca1400_ai_cs AS aB, 'áB' < 'aB' COLLATE utf8mb4_uca1400_ai_cs AS less;
SELECT COUNT(*) FROM t1 WHERE c = 'Sao Paulo';
#CLI: eq2 of 'São Paulo', eq3 of 'SÃO PAULO', aB and COUNT(*) give 0, and less gives 1; expected 1, 1, 1, 1 and 0
#ERR: - (no error)
