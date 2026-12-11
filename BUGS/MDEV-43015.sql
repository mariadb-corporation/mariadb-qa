# Requires MTR & Galera; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY) ENGINE=InnoDB WITH SYSTEM VERSIONING;
SET SESSION system_versioning_alter_history= KEEP;
ALTER TABLE t1 ADD COLUMN b INT;
INSERT INTO t1 VALUES (1, 1);
#CLI: - (no error on node 1); node 2 goes non-primary and leaves the cluster
#ERR: [ERROR] Slave SQL: Error 'Not allowed for system-versioned `test`.`t1`. Change @@system_versioning_alter_history to proceed with ALTER.' on query. Default database: 'test'. Query: 'ALTER TABLE t1 ADD COLUMN b INT', Internal MariaDB error code: 4119
#ERR: [Warning] WSREP: Ignoring error 'Not allowed for system-versioned `test`.`t1`. Change @@system_versioning_alter_history to proceed with ALTER.' on query. Default database: 'test'. Query: 'ALTER TABLE t1 ADD COLUMN b INT', Error_code: 4119
#ERR: [ERROR] Slave SQL: Column 1 of table 'test.t1' cannot be converted from type 'int' to type 'timestamp(6)', Internal MariaDB error code: 1677
#ERR: [ERROR] WSREP: Inconsistency detected: Inconsistent by consensus on 24437174-f063-11f1-982f-6a4575464e82:5
