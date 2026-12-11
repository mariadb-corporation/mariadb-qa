# Requires m/s setup
SET sql_mode='';
CREATE ROLE r1;
GRANT r1 TO current_user;
GRANT SELECT ON * TO '1';

# Replication setup required
CREATE ROLE r1;
GRANT r1 TO CURRENT_USER;
#CLI: - (no error on the master); on the replica, SHOW SLAVE STATUS gives Last_SQL_Errno 1133
#ERR: [ERROR] Slave SQL: Error 'Can't find any matching row in the user table' on query. Default database: 'test'. Query: 'GRANT r1 TO CURRENT_USER', Gtid 0-1-2, Internal MariaDB error code: 1133
#ERR: [Warning] Slave: Can't find any matching row in the user table Error_code: 1133
#ERR: [Warning] Slave: Cannot grant role 'r1' to: ''@'' Error_code: 1961
