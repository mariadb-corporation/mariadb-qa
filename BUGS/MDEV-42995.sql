# Requires MTR & multiple connections; ref bug report for MTR testcase
CREATE GLOBAL TEMPORARY TABLE g (a INT) ON COMMIT PRESERVE ROWS;
BEGIN;
CREATE TEMPORARY TABLE tt SELECT * FROM g;
SET lock_wait_timeout=1;
ALTER TABLE g ADD COLUMN b INT;
COMMIT;
ALTER TABLE g ADD COLUMN b INT;
#CLI: the ALTER TABLE in the other connection gives ERROR HY000: Lock wait timeout exceeded while CREATE TEMPORARY TABLE ... SELECT FROM g is in an open transaction
#ERR: - (no error)
