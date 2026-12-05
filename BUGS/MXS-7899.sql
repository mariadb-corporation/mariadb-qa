# MaxScale required: readwritesplit with a primary and a replica; the ANALYZE UPDATE through MaxScale runs on the replica only
CREATE TABLE t1 (c1 INT);
INSERT INTO t1 VALUES (1);
ANALYZE UPDATE t1 SET c1=2;
SELECT c1 FROM t1;
#CLI: 1 on the primary, 2 on the replica; expected 2 on both
#ERR: - (no error)
