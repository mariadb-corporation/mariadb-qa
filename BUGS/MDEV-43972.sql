SET sql_mode=ORACLE;
CREATE TABLE t (c INT);
INSERT INTO t SELECT a.c FROM t a,t b WHERE a.c=b.c(+);
