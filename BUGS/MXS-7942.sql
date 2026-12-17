# MaxScale required: readwritesplit, a primary and a replica under mariadbmon, log_bin_trust_function_creators=1 on both servers; run the setup on the primary and the session through MaxScale, then compare t2 and @@gtid_binlog_state on the two servers
CREATE TABLE t1 (id INT AUTO_INCREMENT PRIMARY KEY, c1 INT);
CREATE SEQUENCE s1;
CREATE TABLE t2 (c1 INT);
DELIMITER //
CREATE FUNCTION f1() RETURNS INT MODIFIES SQL DATA BEGIN INSERT INTO t2 VALUES (1); RETURN 1; END//
DELIMITER ;
INSERT INTO t1 (c1) VALUES (1);
SET @a = LAST_INSERT_ID();
SELECT LAST_INSERT_ID() INTO @b;
SELECT @a, @b;
SET @c = NEXTVAL(s1);
SET @d = f1();
#CLI: 0 0; expected 1 1. Then t2 holds 1 row on the primary and 2 on the replica
#ERR: - (no error)
