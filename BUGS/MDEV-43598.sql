# Requires m/s replication setup
CREATE GLOBAL TEMPORARY TABLE g (a INT) ENGINE=Aria ON COMMIT PRESERVE ROWS SELECT 1 AS a;
SHOW CREATE TABLE g;
SHOW CREATE TABLE g;
#CLI: the primary's definition has PAGE_CHECKSUM=1, the replica's PAGE_CHECKSUM=0
#ERR: - (no error)
