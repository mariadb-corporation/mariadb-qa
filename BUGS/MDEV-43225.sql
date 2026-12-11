INSTALL SONAME 'ha_connect';
CREATE TABLE t1 (a INT NOT NULL, b TIMESTAMP NULL) ENGINE=InnoDB;
CREATE TABLE t2 ENGINE=CONNECT TABLE_TYPE=PROXY TABNAME=t1;
#CLI: ERROR 1939 (HY000): Engine CONNECT failed to discover table `test`.`t2` with 'CREATE TABLE whatever (`a` INT(11) NOT NULL,`b` DATETIME UNSIGNED) TABLE_TYPE='PROXY' TABNAME='t1' CHARSET=utf8mb4'; expected the table to be created
#ERR: - (no error)
