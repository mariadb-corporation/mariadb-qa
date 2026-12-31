# Requires m/s replication setup
CREATE GLOBAL TEMPORARY TABLE t (id INT AUTO_INCREMENT PRIMARY KEY, v INT) SELECT 1 AS v;
SHOW CREATE TABLE t;
SHOW CREATE TABLE t;
#CLI: the replica's definition has AUTO_INCREMENT=2, the primary's has none
#ERR: - (no error)
