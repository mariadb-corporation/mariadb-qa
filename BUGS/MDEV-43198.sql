INSTALL SONAME 'ha_connect';
CREATE TABLE t1 (a INT NOT NULL, b VARCHAR(10)) ENGINE=CONNECT TABLE_TYPE=CSV PARTITION BY RANGE (a) (PARTITION p1 VALUES LESS THAN (10), PARTITION p2 VALUES LESS THAN (MAXVALUE));
INSERT INTO t1 VALUES (4, 'x'), (24, 'y');
ALTER TABLE t1 CHECK PARTITION p1;
ALTER TABLE t1 TRUNCATE PARTITION p1;
SELECT COUNT(*) FROM t1;
#CLI: CHECK PARTITION gives "Partition p1 returned error" and "Unknown - internal error -4 during operation"; TRUNCATE PARTITION gives ERROR 1030 (HY000): Got error 122 "Internal (unspecified) error in handler" from storage engine CONNECT; COUNT(*) is 2; expected OK, no error and 1
#ERR: - (no error)
