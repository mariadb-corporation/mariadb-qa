# Requires a second connection; ref bug report for MTR testcase. The second connection runs the second SELECT
SELECT GET_LOCK(CONCAT('lock', CHAR(0), 'a'), 0);
SELECT GET_LOCK(CONCAT('lock', CHAR(0), 'b'), 0);
#CLI: the second GET_LOCK() gives 0, where 1 is right, while the first connection holds the lock of the other name
#ERR: - (no error)

SELECT GET_LOCK(CONCAT('lock', CHAR(0), 'a'), 0);
SELECT RELEASE_LOCK(CONCAT('lock', CHAR(0), 'c'));
SELECT IS_FREE_LOCK(CONCAT('lock', CHAR(0), 'a'));
#CLI: RELEASE_LOCK() gives 1, where NULL is right, and IS_FREE_LOCK() then gives 1: the lock of the first name is gone
#ERR: - (no error)
