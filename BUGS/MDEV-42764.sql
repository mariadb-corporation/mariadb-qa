# Requires MTR & Galera; ref bug report for MTR testcase
CREATE SEQUENCE s1 INCREMENT BY 0;
ALTER SEQUENCE s1 RESTART;
#CLI: ERROR 1235 (42000): This version of MariaDB doesn't yet support 'CACHE without INCREMENT BY 0 in Galera cluster'
#ERR: - (no error)
