CREATE TABLE b (id BIGINT);
INSERT INTO b VALUES (0),(1);
CREATE VIEW t AS SELECT id FROM b;
SELECT AVG(id) OVER () FROM t WHERE id < ANY (SELECT id FROM t);
#CLI: no rows; expected one row, 0.0000
#ERR: - (no error)
