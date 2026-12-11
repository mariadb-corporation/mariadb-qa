CREATE TABLE t1 (id INT PRIMARY KEY, a INT, b INT AS (a) VIRTUAL) ENGINE=MyISAM CHECKSUM=1;
INSERT INTO t1 (id,a) VALUES (1,1);
REPLACE INTO t1 (id,a) VALUES (1,2);
CHECK TABLE t1 EXTENDED;
#CLI: CHECK TABLE: warning Record checksum is not the same as checksum stored in the index file, error Corrupt; expected status OK
#ERR: [ERROR] Got an error from thread_id=4, /test/13.3_opt/storage/myisam/ha_myisam.cc:1097
#ERR: [ERROR] MariaDB thread id 4, OS thread handle 128266683516608, query id 25 localhost root Checking table
