# Requires a MySQL 8.0 server: run the first three statements there, dump d1 with the mariadb-dump of CS 13.1 or later, load the dump into the server under test, then run the SELECT
CREATE DATABASE d1;
CREATE TABLE d1.t1 (id INT PRIMARY KEY, created TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP, e INT DEFAULT (id + 100));
INSERT INTO d1.t1 VALUES (1, FROM_UNIXTIME(978310861), 5);
SELECT UNIX_TIMESTAMP(created), e FROM d1.t1 WHERE id = 1;
#CLI: the time of the load, and 101; expected 978310861 and 5
#ERR: - (no error)
