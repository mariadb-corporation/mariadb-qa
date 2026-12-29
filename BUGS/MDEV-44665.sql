# mysqld options required for replay:  --innodb-temp-data-file-path=ibtmp1:12M
CREATE TEMPORARY TABLE t ENGINE=InnoDB SELECT REPEAT('a',1000) AS c FROM seq_1_to_1500;
BEGIN;
UPDATE t SET c='';
ROLLBACK;

# mysqld options required for replay:  --innodb-temp-data-file-path=ibtmp1:12M
CREATE TEMPORARY TABLE t (c VARCHAR(1000), KEY(c(500))) ENGINE=InnoDB SELECT REPEAT('a',1000) AS c FROM seq_1_to_900;
UPDATE t SET c='';

# mysqld options required for replay:  --innodb-undo-tablespaces=0 --innodb-file-per-table=0 --innodb-data-file-path=ibdata1:32M
CREATE TABLE t ENGINE=InnoDB SELECT REPEAT('a',1000) AS c FROM seq_1_to_9500;
BEGIN;
UPDATE t SET c='';
ROLLBACK;
