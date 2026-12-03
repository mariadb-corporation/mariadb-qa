CREATE TABLE t1 (id INT PRIMARY KEY) ENGINE=InnoDB PARTITION BY RANGE (id) (PARTITION p0 VALUES LESS THAN (10));
CREATE TABLE t2 (id INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO t2 VALUES (15);
CREATE TABLE t3 (id INT, FOREIGN KEY (id) REFERENCES t2 (id)) ENGINE=InnoDB;
INSERT INTO t3 VALUES (15);
ALTER TABLE t1 CONVERT TABLE t2 TO PARTITION p1 VALUES LESS THAN (20);
ALTER TABLE t1 DROP PARTITION p1;
SELECT * FROM t1;
#CLI: the DROP PARTITION gives ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails, then the SELECT gives an empty set; expected the row 15, as the DROP PARTITION failed
#ERR: - (no error)

CREATE TABLE t1 (a INT) ENGINE=InnoDB PARTITION BY RANGE (a) (PARTITION p0 VALUES LESS THAN (10));
CREATE TABLE t2 (a INT) ENGINE=MyISAM;
ALTER TABLE t1 CONVERT TABLE t2 TO PARTITION p1 VALUES LESS THAN (20);
#CLI: ERROR 1731 (HY000): Non matching attribute 'ROW_FORMAT' between partition and table; expected ERROR 1497 (HY000): The mix of handlers in the partitions is not allowed in this version of MariaDB, as EXCHANGE PARTITION gives for the same tables
#ERR: - (no error)
