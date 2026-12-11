CREATE TABLE t1 (c BLOB);
INSERT INTO t1 SELECT CONCAT('x', REPEAT('a', 30000)) FROM seq_1_to_100;
INSERT INTO t1 SELECT CONCAT('y', REPEAT('a', 30000)) FROM seq_1_to_60;
CREATE TABLE t2 (c BLOB);
SET SESSION tmp_memory_table_size= 98304;
CREATE TABLE t3 AS SELECT c FROM t1 EXCEPT ALL SELECT c FROM t2;
SET SESSION tmp_memory_table_size= DEFAULT;
SELECT LEFT(c, 1) AS a, LENGTH(c) AS b, COUNT(*) FROM t3 GROUP BY a, b;
#CLI: t3 holds 1 x row and 159 y rows (optimized build), or 1 x row, 61 y rows and 98 rows of 0x8F bytes (debug build), in place of 100 x rows and 60 y rows
#ERR: - (no error); ASAN builds stop on AddressSanitizer: heap-use-after-free in MY_HASH_ADD_STR, my_hash_sort_bin, _ma_unique_hash, maria_write
