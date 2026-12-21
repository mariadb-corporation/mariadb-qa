# Needs the S3 engine and an S3 store: start the server with --plugin-load-add=ha_s3.so --s3=ON and the --s3-host-name, --s3-port, --s3-bucket, --s3-access-key and --s3-secret-key options of the store; ref bug report for MTR testcase
CREATE TABLE t1 (a INT) ENGINE=Aria PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (10), PARTITION p1 VALUES LESS THAN (20));
INSERT INTO t1 VALUES (1), (15);
ALTER TABLE t1 ENGINE=S3;
ALTER TABLE t1 CONVERT PARTITION p1 TO TABLE t2;
SELECT * FROM t2;
SELECT * FROM t2;
CREATE TABLE t3 (a INT) ENGINE=Aria;
INSERT INTO t3 VALUES (15);
ALTER TABLE t3 ENGINE=S3;
ALTER TABLE t1 CONVERT TABLE t3 TO PARTITION p1 VALUES LESS THAN (20);
SHOW TABLES;
#CLI: the first SELECT on t2 returns 15, the second gives ERROR 1146 (42S02): Table 'test.t2' doesn't exist; SHOW TABLES lists #sql-backup-N-t1, t1, t2 and t3; expected t1 and t2, and t2 readable
#ERR: - (no error)
