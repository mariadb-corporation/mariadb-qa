# Requires MTR & multiple connections; ref bug report for MTR testcase
CREATE GLOBAL TEMPORARY TABLE g (a INT) ON COMMIT PRESERVE ROWS;
CREATE GLOBAL TEMPORARY TABLE g2 (a INT) ON COMMIT PRESERVE ROWS;
CREATE USER u@localhost;
GRANT ALL ON test.* TO u@localhost;
SET GLOBAL read_only=1;
DROP TABLE g;
SELECT * FROM g;
SELECT * FROM g2;
ALTER TABLE g2 ADD b INT;
DROP TABLE g;
SHOW TABLES;
SHOW CREATE TABLE g2;
#CLI: user u without READ ONLY ADMIN: the first DROP TABLE g is refused (--read-only), but after SELECT * FROM g/g2 the ALTER TABLE g2 and DROP TABLE g succeed and are binlogged
#ERR: - (no error)
