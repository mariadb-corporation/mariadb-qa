SET @@div_precision_increment=4;
CREATE OR REPLACE TABLE t1 (a INT, v INT GENERATED ALWAYS AS (LENGTH(a/3)), KEY(v)) ENGINE=MyISAM;
INSERT INTO t1 (a) VALUES (1);
SELECT * FROM t1;
FLUSH TABLES;
SET @@div_precision_increment=8;
SELECT * FROM t1;
CHECK TABLE t1;
#CLI: v 6, then v 10; CHECK TABLE: error Checksum for key:  1 doesn't match checksum for records, error Corrupt; expected the same v twice and status OK
#ERR: [ERROR] Got an error from thread_id=4, /test/13.3_dbg/storage/myisam/ha_myisam.cc:1097
#ERR: [ERROR] MariaDB thread id 4, OS thread handle 138080129087168, query id 9 localhost root Checking table

SET @@div_precision_increment=4;
CREATE OR REPLACE TABLE t1 (a INT, v VARCHAR(100) GENERATED ALWAYS AS (a/3.000), KEY(v)) ENGINE=MyISAM;
INSERT INTO t1 (a) VALUES (1);
SELECT * FROM t1;
FLUSH TABLES;
SET @@div_precision_increment=8;
SELECT * FROM t1;
CHECK TABLE t1;
#CLI: v 0.333333333, then v 0.333333333333333333; CHECK TABLE: error Checksum for key:  1 doesn't match checksum for records, error Corrupt; expected the same v twice and status OK
#ERR: [ERROR] Got an error from thread_id=5, /test/13.3_dbg/storage/myisam/ha_myisam.cc:1097
#ERR: [ERROR] MariaDB thread id 5, OS thread handle 138080129087168, query id 19 localhost root Checking table

SET @@div_precision_increment=4;
CREATE OR REPLACE TABLE t1 (a INT, v DECIMAL(48,30) GENERATED ALWAYS AS (a/3.000), KEY(v)) ENGINE=MyISAM;
INSERT INTO t1 (a) VALUES (1);
SELECT * FROM t1;
FLUSH TABLES;
SET @@div_precision_increment=8;
SELECT * FROM t1;
CHECK TABLE t1;
#CLI: v 0.333333333000000000000000000000, then v 0.333333333333333333000000000000; CHECK TABLE: error Checksum for key:  1 doesn't match checksum for records, error Corrupt; expected the same v twice and status OK
#ERR: [ERROR] Got an error from thread_id=6, /test/13.3_dbg/storage/myisam/ha_myisam.cc:1097
#ERR: [ERROR] MariaDB thread id 6, OS thread handle 138080129087168, query id 29 localhost root Checking table

CREATE TABLE t1 (a INT, v DECIMAL(30,10) AS (a/3) VIRTUAL, KEY(v)) ENGINE=InnoDB;
INSERT INTO t1 (a) VALUES (1),(2),(10);
SET SESSION div_precision_increment=10;
FLUSH TABLES;
SELECT COUNT(*) FROM t1 FORCE INDEX(v) WHERE v=0.3333333333;
SELECT COUNT(*) FROM t1 IGNORE INDEX(v) WHERE v=0.3333333333;
#CLI: 0 through the index, 1 by a full scan; expected 1 both ways
#ERR: - (no error)
