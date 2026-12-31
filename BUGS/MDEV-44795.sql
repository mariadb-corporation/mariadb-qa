# Requires MTR & multiple connections; ref bug report for MTR testcase
CREATE TABLE t (a INT) ENGINE=InnoDB;
CREATE GLOBAL TEMPORARY TABLE g (a INT) ENGINE=InnoDB ON COMMIT DELETE ROWS;
START TRANSACTION;
INSERT INTO g VALUES (1);
SET debug_sync= 'open_tables_after_open_and_process_table SIGNAL opened WAIT_FOR go';
LOCK TABLES t READ;
TRUNCATE TABLE t;
SELECT * FROM g;
