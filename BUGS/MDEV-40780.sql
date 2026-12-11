CREATE TABLE b (id BIGINT);
INSERT INTO b VALUES (1),(2);
CREATE VIEW t AS SELECT * FROM b;
SELECT MIN(id) + id FROM t t1 WHERE t1.id >= ANY (SELECT t2.id FROM t t2) GROUP BY t1.id;
#CLI: no rows; expected 2 and 4
#ERR: - (no error)
