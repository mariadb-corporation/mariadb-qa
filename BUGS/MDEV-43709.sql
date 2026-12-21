# Requires m/s setup with binlog_format=ROW
CREATE TEMPORARY TABLE t2 (a VARCHAR(10)) DEFAULT CHARSET=utf8mb3;
CREATE TABLE t1 LIKE t2;
INSERT INTO t1 VALUES ('a');
#CLI: on the slave, t1 has the default character set of the slave, and SHOW SLAVE STATUS gives Last_SQL_Errno 1677
#ERR: [ERROR] Slave SQL: Column 0 of table 'test.t1' cannot be converted from type 'varchar(30 octets)' to type 'varchar(40 octets) character set utf8mb4', Gtid 0-1-2, Internal MariaDB error code: 1677
