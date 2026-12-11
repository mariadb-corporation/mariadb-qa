# Requires MTR & Galera (2 nodes, wsrep_sst_method=mariabackup) with --innodb-buffer-pool-size=32M on the command line of the donor; ref bug report for MTR testcase
SELECT @@GLOBAL.innodb_buffer_pool_size;
#CLI: 33554432 on node 1, the donor; node 2 does not join, as its SST fails
#ERR: mariadb-backup: unknown variable 'innodb-buffer-pool-size=32M'
#ERR: WSREP_SST: [ERROR] mariadb-backup finished with error: 7. Check syslog or 'mariabackup.backup.log' for details
#ERR: [ERROR] WSREP: gcs_group.cpp:gcs_group_handle_join_msg():1283: Will never receive state. Need to abort.

# Requires MTR & Galera (2 nodes, wsrep_sst_method=mariabackup) with --innodb-buffer-pool-size=32M on the command line of the joiner; ref the first comment of the bug report for the MTR testcase
#CLI: - (node 2 does not join, as its SST fails)
#ERR: mariadb-backup: unknown variable 'innodb-buffer-pool-size=32M'
#ERR: WSREP_SST: [ERROR] Cleanup after exit with status: 7
#ERR: [ERROR] WSREP: Application state transfer failed. This is unrecoverable condition, restart required.
