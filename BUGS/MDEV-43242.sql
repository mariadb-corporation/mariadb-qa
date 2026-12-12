CREATE TABLE t1 (t TEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_nopad_ci);
INSERT INTO t1 VALUES ('a'),(_utf8mb4 0xC3A4);
SELECT 'a' = _utf8mb4 0xC3A4 COLLATE utf8mb4_unicode_nopad_ci AS equal;
SELECT COUNT(DISTINCT t) FROM t1;
#CLI: 2; expected 1
#ERR: - (no error)

CREATE TABLE t1 (t TEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_nopad_ci);
INSERT INTO t1 VALUES ('a'),(_utf8mb4 0xC3A4);
INSERT INTO t1 SELECT CONCAT('v', seq) FROM seq_1_to_1000;
SET SESSION tmp_memory_table_size=16384, max_heap_table_size=16384;
SELECT COUNT(DISTINCT t) FROM t1;
#CLI: ERROR 1169 (23000): Can't write, because of unique constraint, to table '(temporary)'; expected 1001
#ERR: - (no error)
