# mysqld options required for replay: --log-bin --binlog-storage-engine=innodb
CREATE TABLE t1 (a INT PRIMARY KEY, b LONGBLOB) ENGINE=InnoDB;
SET binlog_format=ROW;
XA START 'x';
INSERT INTO t1 VALUES (1, 'x');
SAVEPOINT a;
INSERT INTO t1 VALUES (2, REPEAT('y', 40000));
ROLLBACK TO SAVEPOINT a;
INSERT INTO t1 VALUES (3, REPEAT('z', 3000));
SAVEPOINT b;
ROLLBACK TO SAVEPOINT a;
XA END 'x';
XA PREPARE 'x';
XA COMMIT 'x';
DROP TABLE t1;
