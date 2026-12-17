CREATE TABLE t1 (id INT PRIMARY KEY, s INT AS (_utf8mb4'abc' = _utf8mb4'ABC') STORED);
SET character_set_collations='utf8mb4=utf8mb4_uca1400_ai_ci';
FLUSH TABLES;
INSERT INTO t1 (id) VALUES (1);
SET character_set_collations='utf8mb4=utf8mb4_bin';
FLUSH TABLES;
INSERT INTO t1 (id) VALUES (2);
SELECT id, s FROM t1;
#CLI: id 1 s 1, id 2 s 0; expected s 1 for both rows
#ERR: - (no error)

CREATE TABLE t1 (a VARCHAR(10) CHARACTER SET latin1, b INT AS (CONVERT(a USING utf8mb4) = _utf8mb4'X') VIRTUAL, KEY(b)) ENGINE=InnoDB;
INSERT INTO t1 (a) VALUES ('x');
SET SESSION character_set_collations='utf8mb4=utf8mb4_bin';
FLUSH TABLES;
SELECT a, b FROM t1;
DELETE FROM t1;

SET NAMES utf8mb4;
CREATE OR REPLACE TABLE t1 (a VARCHAR(5) CHARACTER SET utf8mb4, b INT AS (CAST(a AS NCHAR(5)) = 's') STORED);
INSERT INTO t1 (a) VALUES ('ß');
CREATE OR REPLACE VIEW v1 AS SELECT a FROM t1 WHERE CAST(a AS NCHAR(5)) = 's';
SELECT a, b, CAST(a AS NCHAR(5)) = 's' AS q FROM t1;
SELECT COUNT(*) FROM v1;
#CLI: b is 0 and the view finds 0 rows, while q is 1; expected b 1 and 1 row
#ERR: - (no error)
