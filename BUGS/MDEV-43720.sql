# A foreign key id of 512 bytes: the database and the table name take 250 bytes each, and fk_b_to_a1 takes 10; with fk_b_to_a both statements work
SET NAMES utf8mb4;
CREATE DATABASE 中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中;
CREATE TABLE 中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中.中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中 (a INT PRIMARY KEY, b INT, CONSTRAINT fk_b_to_a1 FOREIGN KEY (b) REFERENCES 中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中.中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中 (a)) ENGINE=InnoDB;
#CLI: ERROR 1005 (HY000): Can't create table `中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中`.`中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中` (errno: 126 "Index is corrupted"); expected no error
#ERR: [ERROR] mariadbd: Index for table '中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中' is corrupt; try to repair it
CREATE TABLE 中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中.t1 (a INT PRIMARY KEY, b INT, CONSTRAINT fk_b_to_a1 FOREIGN KEY (b) REFERENCES 中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中.t1 (a)) ENGINE=InnoDB;
RENAME TABLE 中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中.t1 TO 中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中.中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中;
#CLI: ERROR 1025 (HY000): Error on rename of './@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e' to './@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e2d@4e' (errno: 126 "Index is corrupted"); expected no error
#ERR: [ERROR] InnoDB: In RENAME TABLE table `中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中`.`中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中` is referenced in foreign key constraints which are not compatible with the new table definition.
DROP DATABASE 中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中中;
