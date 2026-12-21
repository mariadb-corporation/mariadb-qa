# MaxScale required: readwritesplit with a master and a slave under mariadbmon, both servers with --lower-case-table-names=1; run the first two lines on the master, the rest through MaxScale in one session with --force
CREATE TABLE t1 (c1 INT);
INSERT INTO t1 VALUES (100);
CREATE TEMPORARY TABLE T1 (c1 INT);
INSERT INTO T1 VALUES (1);
CREATE TEMPORARY TABLE T2 (c1 INT);
INSERT INTO T2 VALUES (2);
SELECT c1 FROM T1;
SELECT c1 FROM t1;
SELECT c1 FROM TEST.T1;
SELECT c1 FROM t2;
#CLI: 1, 100, 100, then ERROR 1146 (42S02): Table 'test.t2' doesn't exist; expected 1, 1, 1 and 2
#ERR: - (no error)
