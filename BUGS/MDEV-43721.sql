SET @save_ahi= @@GLOBAL.innodb_adaptive_hash_index;
SET GLOBAL innodb_adaptive_hash_index= ON;
CREATE TABLE t1 (a INT NOT NULL, PRIMARY KEY (a) COMPLETE_FIELDS= 0) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1),(2);
SELECT COUNT((SELECT a FROM t1 WHERE a= 0 * seq)) FROM seq_1_to_200;
SELECT a FROM t1 WHERE a= 2;
DROP TABLE t1;
SET GLOBAL innodb_adaptive_hash_index= @save_ahi;
