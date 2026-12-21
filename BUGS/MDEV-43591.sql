CREATE TABLE ---------------------------------------- (value VARCHAR(30)) ENGINE=InnoDB;
SET innodb_ft_user_stopword_table='test/@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d@002d';
CREATE TABLE t (a TEXT, FULLTEXT(a)) ENGINE=InnoDB;
DROP TABLE t, ----------------------------------------;

CREATE TABLE t (id INT PRIMARY KEY, a TEXT, FULLTEXT(a)) ENGINE=InnoDB CHARSET=utf8mb4;
INSERT INTO t VALUES (1, REPEAT(_utf8mb4 X'EAB080', 80)), (2, 'xyz');
DELETE FROM t WHERE id=2;
SET GLOBAL innodb_optimize_fulltext_only=1;
OPTIMIZE TABLE t;
SET GLOBAL innodb_optimize_fulltext_only=0;
DROP TABLE t;
