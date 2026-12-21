# MaxScale required: readwritesplit with a master and a slave under mariadbmon; run through MaxScale in autocommit mode, the last two lines in a second session
CREATE GLOBAL TEMPORARY TABLE t2 (c1 INT) ON COMMIT PRESERVE ROWS;
INSERT INTO t2 VALUES (1);
SELECT COUNT(*) FROM t2;
INSERT INTO t2 VALUES (1), (2);
SELECT COUNT(*) FROM t2;
#CLI: 0, then 0 in the second session; expected 1 and 2
#ERR: - (no error)
