# Requires --log-bin, --debug-sync-timeout=300 and two connections: run each SET DEBUG_SYNC and CREATE in the second one; at its wait, kill the server, restart it, then run the two SELECT statements after it; ref bug report for MTR testcase
SELECT @@gtid_binlog_pos;
SET DEBUG_SYNC='ha_commit_trans_after_acquire_commit_lock SIGNAL hit WAIT_FOR go';
CREATE PROCEDURE p1() SELECT 1;
SELECT @@gtid_binlog_pos;
SELECT COUNT(*) FROM mysql.proc WHERE name = 'p1';
SET DEBUG_SYNC='ha_commit_trans_after_acquire_commit_lock SIGNAL hit WAIT_FOR go';
CREATE USER u1@localhost;
SELECT @@gtid_binlog_pos;
SELECT COUNT(*) FROM mysql.global_priv WHERE user = 'u1';
#CLI: @@gtid_binlog_pos moves on with each CREATE, and both COUNT(*) give 0; expected 1, or the same GTID position
#ERR: [ERROR] mariadbd: Got error '145 "Table was marked as crashed and should be repaired"' for './mysql/global_priv'
