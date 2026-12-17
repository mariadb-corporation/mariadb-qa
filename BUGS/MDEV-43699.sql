# Requires a second connection; ref bug report for MTR testcase. The first connection runs FLUSH TABLES WITH READ LOCK, and the second the SET and the CREATE USER
FLUSH TABLES WITH READ LOCK;
SET SESSION lock_wait_timeout= 1;
CREATE USER u1;
#CLI: CREATE USER waits in "Waiting for backup lock" for as long as FLUSH TABLES WITH READ LOCK is held; expected ERROR 1205 after 1 second
#ERR: - (no error)
