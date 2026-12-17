# MaxScale required: readwritesplit with a primary and a replica under mariadbmon; run the first two lines on the primary, the rest through MaxScale in one session with --force
CREATE TABLE t1 (c1 INT);
INSERT INTO t1 VALUES (7), (8), (9);
CREATE TEMPORARY TABLE t2 (c1 INT);
INSERT INTO t2 VALUES (1);
RENAME TABLE t2 TO t3;
SELECT COUNT(*) FROM t3;
ALTER TABLE t3 RENAME TO t4;
SELECT COUNT(*) FROM t4;
RENAME TABLE t4 TO t1;
SELECT COUNT(*) FROM t1;
#CLI: ERROR 1146 (42S02): Table 'test.t3' doesn't exist, ERROR 1146 (42S02): Table 'test.t4' doesn't exist, then 3; expected 1, 1 and 1
#ERR: - (no error)
