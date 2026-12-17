set sql_mode='';  
SET GLOBAL event_scheduler= ON;
CREATE TABLE t1 (a INT) ENGINE=InnoDB;
CREATE EVENT e1 ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 1 SECOND DO SELECT COUNT(*) + SLEEP(10) INTO @n FROM mysql.innodb_table_stats;
CREATE EVENT e2 ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 3 SECOND DO ALTER TABLE mysql.innodb_table_stats FORCE;
DO SLEEP(5);
SET GLOBAL lock_wait_timeout= 1;
RENAME TABLE t1 TO t2;

# Requires four connections; ref bug report for MTR testcase. The first runs the BEGIN, the SELECT and the COMMIT, the second the ALTER TABLE, the third the KILL QUERY of the RENAME TABLE, and the fourth the RENAME TABLE
CREATE TABLE p (id INT PRIMARY KEY) ENGINE=InnoDB;
CREATE TABLE c (id INT PRIMARY KEY, pid INT, FOREIGN KEY (pid) REFERENCES p (id)) ENGINE=InnoDB;
INSERT INTO p VALUES (1);
INSERT INTO c VALUES (1, 1);
BEGIN;
SELECT COUNT(*) FROM c;
ALTER TABLE c ADD COLUMN x INT;
SET SESSION lock_wait_timeout= 1;
RENAME TABLE p TO p2;
KILL QUERY 1;
COMMIT;
#CLI: RENAME TABLE keeps waiting after the lock_wait_timeout of 1 second, where ERROR 1205 is right; after KILL QUERY it ends only at the COMMIT; a debug server then stops with Assertion `!postponed_handler.has_errors()' failed
#ERR: - (no error on an optimized server)
