CREATE TABLE t1 (id VARCHAR(10) PRIMARY KEY, v VECTOR(2) NOT NULL, VECTOR INDEX (v)) ENGINE=InnoDB;
INSERT INTO t1 VALUES ('a',VEC_FromText('[1,1]')),('b',VEC_FromText('[2,2]')),('c',VEC_FromText('[3,3]'));
ALTER TABLE t1 MODIFY id VARCHAR(20);
REPAIR TABLE t1;
SELECT id FROM t1 ORDER BY VEC_DISTANCE_EUCLIDEAN(v, VEC_FromText('[2.1,2.1]')) LIMIT 2;
#CLI: ERROR 1034 (HY000): Index for table 't1' is corrupt; try to repair it
#ERR: [ERROR] Got error 126 when reading table './test/t1'
#ERR: [ERROR] mariadbd: Index for table 't1' is corrupt; try to repair it

CREATE TABLE t2 (id VARCHAR(10) PRIMARY KEY, v VECTOR(2) NOT NULL, VECTOR INDEX (v)) ENGINE=InnoDB;
ALTER TABLE t2 MODIFY id VARCHAR(20);
INSERT INTO t2 VALUES ('a',VEC_FromText('[1,1]'));
