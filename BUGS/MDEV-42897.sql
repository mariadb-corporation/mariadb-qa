CREATE TABLE t1 (c CHAR(120));
INSERT INTO t1 VALUES ('a'),('b'),('c');
SET SESSION tmp_table_size= 1073741824;
SET SESSION max_heap_table_size= 1073741824;
FLUSH STATUS;
SELECT DISTINCT c FROM t1;
SHOW SESSION STATUS LIKE 'Max_memory_used';
#CLI: Max_memory_used 71435688; expected under 16777216
#ERR: - (no error)
