# Requires a second connection; ref bug report for MTR testcase. The first connection runs FLUSH TABLES WITH READ LOCK, the second the CREATE SERVER, and once that waits, the first the FLUSH PRIVILEGES
FLUSH TABLES WITH READ LOCK;
CREATE SERVER s1 FOREIGN DATA WRAPPER mysql OPTIONS (HOST 'localhost', DATABASE 'test');
FLUSH PRIVILEGES;
#CLI: FLUSH PRIVILEGES does not return while the CREATE SERVER waits in "Waiting for backup lock"; it returns only after KILL QUERY of the CREATE SERVER; expected it to return at once
#ERR: - (no error)
