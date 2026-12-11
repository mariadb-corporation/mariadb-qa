# mysqld options required for replay:  --log_bin --binlog_storage_engine=innodb --binlog_format=ROW --max_binlog_size=64K
CREATE TABLE t1 (a INT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
DELIMITER //
CREATE PROCEDURE p1() BEGIN DECLARE i INT DEFAULT 1; WHILE i <= 2000 DO SET SESSION server_id= 4294967295 - i; SET SESSION gtid_domain_id= 4294967295 - i; INSERT INTO t1 VALUES (i, 'x'); SET i= i + 1; END WHILE; END//
DELIMITER ;
CALL p1();
SET SESSION server_id= 1;
SET SESSION gtid_domain_id= 0;
INSERT INTO t1 VALUES (-1, REPEAT('y', 30000));
INSERT INTO t1 VALUES (-2, REPEAT('y', 30000));
INSERT INTO t1 VALUES (-3, REPEAT('y', 30000));
INSERT INTO t1 VALUES (-4, REPEAT('y', 30000));
INSERT INTO t1 VALUES (-5, REPEAT('y', 30000));
INSERT INTO t1 VALUES (-6, REPEAT('y', 30000));
INSERT INTO t1 VALUES (-7, REPEAT('y', 30000));
INSERT INTO t1 VALUES (-8, REPEAT('y', 30000));
INSERT INTO t1 VALUES (-9, REPEAT('y', 30000));
INSERT INTO t1 VALUES (-10, REPEAT('y', 30000));
#CLI: - (no error); the INSERT of row -4 does not return, and stays in state Commit in SHOW PROCESSLIST
#ERR: [ERROR] InnoDB: Internal inconsistency with mini-transaction that spans more than two binlog files. Recovery may be affected until the next checkpoint.
