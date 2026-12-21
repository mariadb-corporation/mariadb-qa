# MaxScale required: readwritesplit with a master and a slave under mariadbmon; run the first two lines on the master, the rest through MaxScale in one session
CREATE TABLE t1 (c1 INT);
INSERT INTO t1 VALUES (1);
BEGIN;
UPDATE t1 SET c1 = 2;
SELECT c1 INTO @a FROM t1;
SET @b = (SELECT c1 FROM t1);
SELECT @a, @b;
COMMIT;
SELECT @a, @b;
#CLI: 2 2, then 1 1 after the COMMIT; expected 2 2 both times
#ERR: - (no error)
