SET GLOBAL query_cache_size= 1048576;
SET GLOBAL query_cache_type= 1;
SET SESSION query_cache_type= 1;
CREATE TABLE t1 (a INT PRIMARY KEY);
INSERT INTO t1 VALUES (1), (2), (3);
SELECT COUNT(*) FROM t1;
CREATE OR REPLACE TABLE t1 (a INT PRIMARY KEY);
SELECT COUNT(*) FROM t1;
#CLI: the last SELECT gives 3 from the query cache, where 0 is right
#ERR: - (no error)
