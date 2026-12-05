# Replication setup required; ref bug report for MTR testcase
EXECUTE IMMEDIATE 'CREATE EVENT e1 ON SCHEDULE EVERY ? DAY DO SET @a=1' USING 3;
#CLI: - (no error on the master); on the replica, SHOW SLAVE STATUS gives Last_SQL_Errno 1064
#ERR: [ERROR] Slave SQL: Error 'You have an error in your SQL syntax; check the manual that corresponds to your MariaDB server version for the right syntax to use near '? DAY DO SET @a=1' at line 1' on query. Default database: 'test'. Query: 'CREATE DEFINER=`root`@`localhost` EVENT e1 ON SCHEDULE EVERY ? DAY DO SET @a=1', Gtid 0-1-1, Internal MariaDB error code: 1064
#ERR: [Warning] Slave: You have an error in your SQL syntax; check the manual that corresponds to your MariaDB server version for the right syntax to use near '? DAY DO SET @a=1' at line 1 Error_code: 1064
#ERR: [ERROR] Error running query, slave SQL thread aborted. Fix the problem, and restart the slave SQL thread with "SLAVE START". We stopped at log 'master-bin.000001' position 330; GTID position ''
