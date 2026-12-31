# Requires MTR & multiple connections; ref bug report for MTR testcase
CREATE GLOBAL TEMPORARY TABLE g (a INT) ON COMMIT PRESERVE ROWS;
INSERT INTO g VALUES (1);
ALTER TABLE g FORCE;
SELECT * FROM g;
PREPARE s FROM 'SELECT * FROM g';
EXECUTE s;
EXECUTE IMMEDIATE 'SELECT * FROM g';
DROP TABLE g;
SELECT * FROM g;
PREPARE s FROM 'SELECT * FROM g';
#CLI: EXECUTE s and EXECUTE IMMEDIATE give ERROR HY000: Prepared statement needs to be re-prepared
#ERR: - (no error)
