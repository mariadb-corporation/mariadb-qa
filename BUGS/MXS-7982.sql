# MaxScale required: readwritesplit with a primary and a replica under mariadbmon; run the first two lines on the primary, the rest through MaxScale in one session, then compare t1 on the two servers
CREATE TABLE t1 (c1 INT);
INSERT INTO t1 VALUES (1);
SET SESSION TRANSACTION READ ONLY;
SET SESSION transaction_read_only=0;
BEGIN;
INSERT INTO t1 VALUES (2);
COMMIT;
#CLI: t1 holds 1 on the primary and 1,2 on the replica; expected 1,2 on both
#ERR: - (no error)
