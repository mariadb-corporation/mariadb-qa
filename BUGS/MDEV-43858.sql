SET sql_mode=ORACLE;
CREATE TABLE t1 (x INT);
SELECT COUNT(*) FROM t1 a, t1 b, t1 c, t1 d, t1 e
WHERE a.x(+) = b.x AND a.x(+) = c.x AND b.x(+) = d.x AND b.x(+) = e.x;
DROP TABLE t1;
