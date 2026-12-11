# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb --max_binlog_size=64K
CREATE TABLE t1 (a INT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE p1() BEGIN DECLARE i INT DEFAULT 1; WHILE i <= 4000 DO SET SESSION server_id= 4294967295 - i; SET SESSION gtid_domain_id= 4294967295 - i; INSERT INTO t1 VALUES (i, 'x'); SET i= i + 1; END WHILE; END//
DELIMITER ;
CALL p1();
SET SESSION server_id= 1;
SET SESSION gtid_domain_id= 0;
INSERT INTO t1 VALUES (-1, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-2, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-3, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-4, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-5, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-6, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-7, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-8, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-9, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-10, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-11, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-12, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-13, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-14, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-15, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-16, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-17, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-18, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-19, REPEAT('y', 3000));
INSERT INTO t1 VALUES (-20, REPEAT('y', 3000));
SHUTDOWN;
#CLI: - (no error); after the SHUTDOWN the server does not start again
#ERR: [ERROR] InnoDB: Corrupt binlog found on page 1 in binlog number 21: Binlog record starts with continuation chunk
#ERR: [ERROR] Can't init tc log
#ERR: [ERROR] Aborting

# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb --max_binlog_size=64K
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE p1() BEGIN DECLARE i INT DEFAULT 1; WHILE i <= 4000 DO SET SESSION server_id= 4294967295 - i; SET SESSION gtid_domain_id= 4294967295 - i; INSERT INTO t1 VALUES (i, 1); SET i= i + 1; END WHILE; END//
DELIMITER ;
CALL p1();
SET SESSION server_id= 1;
SET SESSION gtid_domain_id= 0;
FLUSH BINARY LOGS;
INSERT INTO t1 VALUES (0, 2);
SELECT LENGTH(@@gtid_binlog_state);
SHUTDOWN;
#CLI: 96013; after the next start, SELECT LENGTH(@@gtid_binlog_state) gives 5; expected 96013
#ERR: - (no error)
