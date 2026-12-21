# MaxScale required: readwritesplit with a master and a slave under mariadbmon; run the first three lines on the master, then STOP SLAVE; CHANGE MASTER TO MASTER_DELAY=60; START SLAVE; on the slave, then the rest through MaxScale in one session with --force
CREATE TABLE t1 (c1 INT);
INSERT INTO t1 VALUES (1);
CREATE TABLE t2 (c1 INT);
LOCK TABLES t1 WRITE;
UPDATE t1 SET c1 = c1 + 1;
SELECT c1 FROM t1;
SELECT COUNT(*) FROM t2;
UNLOCK TABLES;
#CLI: 1, then 0; expected 2, then ERROR 1100 (HY000): Table 't2' was not locked with LOCK TABLES
#ERR: - (no error)
