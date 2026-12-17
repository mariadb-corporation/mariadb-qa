# Requires a second connection; ref bug report for MTR testcase. The first connection runs the first SET, the BEGIN and the first SELECT, and the second the other statements
CREATE TABLE vt (id INT PRIMARY KEY, v VECTOR(3) NOT NULL, VECTOR INDEX idx_v (v)) ENGINE=InnoDB;
INSERT INTO vt VALUES (1, VEC_FromText('[2,0,0]')), (2, VEC_FromText('[4,0,0]')), (3, VEC_FromText('[6,0,0]')), (4, VEC_FromText('[8,0,0]'));
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
BEGIN;
SELECT id FROM vt WHERE id = 1 FOR UPDATE;
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
BEGIN;
SELECT id FROM vt ORDER BY id LIMIT 4 FOR UPDATE SKIP LOCKED;
EXPLAIN SELECT id FROM vt ORDER BY VEC_DISTANCE_EUCLIDEAN(v, VEC_FromText('[1,0,0]')) LIMIT 4 FOR UPDATE SKIP LOCKED;
SELECT id FROM vt ORDER BY VEC_DISTANCE_EUCLIDEAN(v, VEC_FromText('[1,0,0]')) LIMIT 4 FOR UPDATE SKIP LOCKED;
#CLI: Empty set; expected 2, 3 and 4

# Requires a second connection; ref bug report for MTR testcase. The first connection runs the first SET, the BEGIN and the first SELECT, and the second the other statements
CREATE TABLE vt (id INT PRIMARY KEY, v VECTOR(2) NOT NULL, VECTOR INDEX idx_v (v)) ENGINE=InnoDB;
INSERT INTO vt VALUES (1, VEC_FromText('[1,0]')), (2, VEC_FromText('[2,0]'));
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
BEGIN;
SELECT id FROM vt WHERE id = 1 FOR UPDATE;
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
BEGIN;
SELECT id FROM vt ORDER BY VEC_DISTANCE_EUCLIDEAN(v, VEC_FromText('[0,0]')) LIMIT 2 FOR UPDATE SKIP LOCKED;
COMMIT;
ROLLBACK;
#CLI: Empty set; expected 2

# Requires a second connection; ref bug report for MTR testcase. The first connection runs the first BEGIN and the first SELECT, and the second the other statements
CREATE TABLE t1 (id INT PRIMARY KEY, v VECTOR(2) NOT NULL, VECTOR INDEX (v)) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1, VEC_FromText('[0,0]')), (2, VEC_FromText('[1,1]')), (3, VEC_FromText('[2,2]'));
BEGIN;
SELECT id FROM t1 WHERE id = 1 FOR UPDATE;
BEGIN;
SET @id= 0;
SELECT id INTO @id FROM t1 ORDER BY VEC_DISTANCE_EUCLIDEAN(v, VEC_FromText('[0,0]')) LIMIT 1 FOR UPDATE SKIP LOCKED;
SELECT @id;
COMMIT;
#CLI: @id is 0, so no row was read; expected 2
#ERR: - (no error)
