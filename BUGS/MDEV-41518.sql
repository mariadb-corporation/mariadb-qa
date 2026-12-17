CREATE TABLE t_year (id INT, y YEAR);
INSERT INTO t_year VALUES (1, 2000), (2, 1999), (3, 2001), (4, 0000), (5, 2099);
SELECT id, y FROM t_year WHERE y = '2000.9';
#CLI: the row (3, 2001); expected no rows
#ERR: - (no error)

CREATE TABLE t1 (y YEAR);
INSERT INTO t1 VALUES (0),(2020);
SELECT COUNT(*) FROM t1 WHERE y = TIME'10:00:00';
#CLI: 1 (the row 0000); expected 0
#ERR: - (no error)
