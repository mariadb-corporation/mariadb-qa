# Requires six connections that run the six DROP TABLE statements at the same time; ref bug report for MTR testcase
SET foreign_key_checks = OFF;
CREATE TABLE tbl0 (id0 int unsigned not null, id1 int unsigned not null, id2 int unsigned not null, primary key (id0), foreign key fk01 (id1) references tbl1 (id1), foreign key fk02 (id2) references tbl2 (id2)) ENGINE=InnoDB;
CREATE TABLE tbl1 (id1 int unsigned not null, id2 int unsigned not null, id3 int unsigned not null, primary key (id1), foreign key fk12 (id2) references tbl2 (id2), foreign key fk13 (id3) references tbl3 (id3)) ENGINE=InnoDB;
CREATE TABLE tbl2 (id2 int unsigned not null, id3 int unsigned not null, id4 int unsigned not null, primary key (id2), foreign key fk23 (id3) references tbl3 (id3), foreign key fk24 (id4) references tbl4 (id4)) ENGINE=InnoDB;
CREATE TABLE tbl3 (id3 int unsigned not null, id4 int unsigned not null, id5 int unsigned not null, primary key (id3), foreign key fk34 (id4) references tbl4 (id4), foreign key fk35 (id5) references tbl5 (id5)) ENGINE=InnoDB;
CREATE TABLE tbl4 (id4 int unsigned not null, id5 int unsigned not null, id0 int unsigned not null, primary key (id4), foreign key fk45 (id5) references tbl5 (id5), foreign key fk40 (id0) references tbl0 (id0)) ENGINE=InnoDB;
CREATE TABLE tbl5 (id5 int unsigned not null, id0 int unsigned not null, id1 int unsigned not null, primary key (id5), foreign key fk50 (id0) references tbl0 (id0), foreign key fk51 (id1) references tbl1 (id1)) ENGINE=InnoDB;
SET foreign_key_checks = OFF, lock_wait_timeout = 5, innodb_lock_wait_timeout = 5;
DROP TABLE tbl0;
SET foreign_key_checks = OFF, lock_wait_timeout = 5, innodb_lock_wait_timeout = 5;
DROP TABLE tbl1;
SET foreign_key_checks = OFF, lock_wait_timeout = 5, innodb_lock_wait_timeout = 5;
DROP TABLE tbl2;
SET foreign_key_checks = OFF, lock_wait_timeout = 5, innodb_lock_wait_timeout = 5;
DROP TABLE tbl3;
SET foreign_key_checks = OFF, lock_wait_timeout = 5, innodb_lock_wait_timeout = 5;
DROP TABLE tbl4;
SET foreign_key_checks = OFF, lock_wait_timeout = 5, innodb_lock_wait_timeout = 5;
DROP TABLE tbl5;

# Requires six connections that run the six DROP TABLE statements at the same time; ref bug report for MTR testcase
SET foreign_key_checks = OFF;
CREATE TABLE tbl0 (id0 int unsigned not null, id1 int unsigned not null, id2 int unsigned not null, primary key (id0), foreign key fk01 (id1) references tbl1 (id1), foreign key fk02 (id2) references tbl2 (id2)) ENGINE=InnoDB;
CREATE TABLE tbl1 (id1 int unsigned not null, id2 int unsigned not null, id3 int unsigned not null, primary key (id1), foreign key fk12 (id2) references tbl2 (id2), foreign key fk13 (id3) references tbl3 (id3)) ENGINE=InnoDB;
CREATE TABLE tbl2 (id2 int unsigned not null, id3 int unsigned not null, id4 int unsigned not null, primary key (id2), foreign key fk23 (id3) references tbl3 (id3), foreign key fk24 (id4) references tbl4 (id4)) ENGINE=InnoDB;
CREATE TABLE tbl3 (id3 int unsigned not null, id4 int unsigned not null, id5 int unsigned not null, primary key (id3), foreign key fk34 (id4) references tbl4 (id4), foreign key fk35 (id5) references tbl5 (id5)) ENGINE=InnoDB;
CREATE TABLE tbl4 (id4 int unsigned not null, id5 int unsigned not null, id0 int unsigned not null, primary key (id4), foreign key fk45 (id5) references tbl5 (id5), foreign key fk40 (id0) references tbl0 (id0)) ENGINE=InnoDB;
CREATE TABLE tbl5 (id5 int unsigned not null, id0 int unsigned not null, id1 int unsigned not null, primary key (id5), foreign key fk50 (id0) references tbl0 (id0), foreign key fk51 (id1) references tbl1 (id1)) ENGINE=InnoDB;
DROP TABLE tbl0;
SET STATEMENT foreign_key_checks=off FOR DROP TABLE tbl1;
SET STATEMENT foreign_key_checks=off FOR DROP TABLE tbl2;
SET STATEMENT foreign_key_checks=off FOR DROP TABLE tbl3;
SET STATEMENT foreign_key_checks=off FOR DROP TABLE tbl4;
SET STATEMENT foreign_key_checks=off FOR DROP TABLE tbl5;

# Requires four connections; ref bug report for MTR testcase. The first runs the BEGIN, the SELECT and the COMMIT, the second the ALTER TABLE, the third the KILL QUERY of the RENAME TABLE, and the fourth the RENAME TABLE
CREATE TABLE p (id INT PRIMARY KEY) ENGINE=InnoDB;
CREATE TABLE c (id INT PRIMARY KEY, pid INT, FOREIGN KEY (pid) REFERENCES p (id)) ENGINE=InnoDB;
INSERT INTO p VALUES (1);
INSERT INTO c VALUES (1, 1);
BEGIN;
SELECT COUNT(*) FROM c;
ALTER TABLE c ADD COLUMN x INT;
SET SESSION lock_wait_timeout= 1;
RENAME TABLE p TO p2;
KILL QUERY 1;
COMMIT;
#CLI: RENAME TABLE keeps waiting after the lock_wait_timeout of 1 second, where ERROR 1205 is right; after KILL QUERY it ends only at the COMMIT; a debug server then stops with Assertion `!postponed_handler.has_errors()' failed
#ERR: - (no error on an optimized server)
