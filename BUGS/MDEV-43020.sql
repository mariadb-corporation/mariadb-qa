# Requires standard m/s setup, binlog_format=MIXED or STATEMENT
CREATE TABLE t1 (a INT PRIMARY KEY, b VARCHAR(50));
SET SESSION div_precision_increment= 10;
INSERT INTO t1 VALUES (1, 1/3);
SET SESSION default_week_format= 3;
INSERT INTO t1 VALUES (2, WEEK('2024-01-01'));
SET SESSION default_regex_flags= 'DOTALL';
INSERT INTO t1 VALUES (3, CONCAT('a', CHAR(10), 'b') REGEXP '^a.b$');
SELECT * FROM t1 ORDER BY a;
#CLI: 1 0.333333333, 2 0, 3 0 on the replica; expected 1 0.333333333333333333, 2 1, 3 1, as on the primary
#ERR: - (no error)

# Requires standard m/s setup, binlog_format=MIXED or STATEMENT
CREATE TABLE t1 (a DATETIME);
SET SESSION old_mode= 'ZERO_DATE_TIME_CAST';
INSERT INTO t1 VALUES (CAST(TIME'10:00:00' AS DATETIME));
SELECT a FROM t1;
#CLI: 2026-12-15 10:00:00 on the replica; expected 0000-00-00 10:00:00, as on the primary
#ERR: - (no error)

# Requires standard m/s setup
SET SESSION old_mode= 'UTF8_IS_UTF8MB3';
CREATE TABLE t1 (a VARCHAR(10) CHARACTER SET utf8);
SELECT CHARACTER_SET_NAME FROM information_schema.COLUMNS WHERE TABLE_NAME = 't1';
#CLI: utf8mb4 on the replica; expected utf8mb3, as on the primary
#ERR: - (no error)

# Requires m/s setup with a master of CS 12.3 or older and a slave of CS 13.1 or newer, default settings, binlog_format=ROW
CREATE TABLE t1 (id INT PRIMARY KEY, a VARCHAR(10) CHARACTER SET utf8) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1, 'x');
#CLI: - (no error on the master; on the slave, SHOW SLAVE STATUS gives Slave_SQL_Running: No and Last_SQL_Errno: 1677)
#ERR: [ERROR] Slave SQL: Column 1 of table 'test.t1' cannot be converted from type 'varchar(30 octets)' to type 'varchar(40 octets) character set utf8mb4', Gtid 0-1-4, Internal MariaDB error code: 1677
