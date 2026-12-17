SELECT 1 + 1 FOR UPDATE;
CREATE OR REPLACE TABLE t1 AS SELECT 1 + 1 FOR UPDATE;
SHOW CREATE TABLE t1;
#CLI: the column of the SELECT and of t1 is named `1 + 1 FOR`; expected `1 + 1`
#ERR: - (no error)
