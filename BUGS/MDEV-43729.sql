# Replication setup required
CREATE TABLE t1 (a INT);
SET @v= 5;
PREPARE s FROM 'CREATE TRIGGER tr1 BEFORE INSERT ON t1 FOR EACH ROW SET NEW.a= ?';
EXECUTE s USING @v;
PREPARE s FROM 'CREATE PROCEDURE p1() SELECT ?';
EXECUTE s USING @v;
PREPARE s FROM 'CREATE FUNCTION f1() RETURNS INT RETURN ?';
EXECUTE s USING @v;
PREPARE s FROM 'CREATE EVENT e1 ON SCHEDULE EVERY 1 HOUR DO INSERT INTO t1 VALUES (?)';
EXECUTE s USING @v;
INSERT INTO t1 VALUES (1);
CALL p1();
SELECT f1();
#CLI: INSERT: ERROR 1710 (42000): Trigger 'tr1' has an error in its body: 'You have an error in your SQL syntax; check the manual that corresponds to your MariaDB server version for the right syntax to use near '?' at line 1'; CALL p1() and SELECT f1(): ERROR 1457 (HY000): Failed to load routine test.p1 (internal code -6). For more details, run SHOW WARNINGS; expected each statement to run, or the PREPARE to be refused
#ERR: [ERROR] Slave SQL: Error 'You have an error in your SQL syntax; check the manual that corresponds to your MariaDB server version for the right syntax to use near '?' at line 1' on query. Default database: 'test'. Query: 'CREATE DEFINER=`root`@`localhost` TRIGGER tr1 BEFORE INSERT ON t1 FOR EACH ROW SET NEW.a= ?', Gtid 0-1-2, Internal MariaDB error code: 1064
#ERR: [Warning] Slave: You have an error in your SQL syntax; check the manual that corresponds to your MariaDB server version for the right syntax to use near '?' at line 1 Error_code: 1064
#ERR: [ERROR] Error running query, slave SQL thread aborted. Fix the problem, and restart the slave SQL thread with "SLAVE START". We stopped at log 'master-bin.000001' position 471; GTID position '0-1-1'
