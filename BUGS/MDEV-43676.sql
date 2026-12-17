# Requires the t1.ibd of CS 11.4 or older: there, CREATE TABLE t1 (a INT) ENGINE=InnoDB WITH SYSTEM VERSIONING, INSERT INTO t1 VALUES (1) and FLUSH TABLES t1 FOR EXPORT; copy that t1.ibd into the test database directory after the DISCARD TABLESPACE below
CREATE TABLE t1 (a INT) ENGINE=InnoDB WITH SYSTEM VERSIONING;
ALTER TABLE t1 DISCARD TABLESPACE;
ALTER TABLE t1 IMPORT TABLESPACE;
SELECT COUNT(*) FROM t1;
SELECT a, row_end FROM t1 FOR SYSTEM_TIME ALL;
#CLI: 0, and FOR SYSTEM_TIME ALL gives the row with row_end 2038-01-19 03:14:07.999999 (time_zone +00:00); expected 1, with row_end 2106-02-07 06:28:15.999999
#ERR: - (no error)
