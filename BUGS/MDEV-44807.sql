CREATE FUNCTION f (r ROW(a INT,b INT)) RETURNS INT RETURN (SELECT 1 WHERE (1,2) IN (r,r));
SELECT f(ROW(1,2));

SET in_predicate_conversion_threshold=2;
CREATE PROCEDURE p (r ROW(a INT,b INT)) SELECT 1 WHERE (1,2) IN (r,r);
CALL p(ROW(1,2));
CALL p(ROW(1,2));

SET in_predicate_conversion_threshold=2;
SELECT 1 WHERE (1,2) IN ((SELECT 1,2),(3,4));
PREPARE s FROM 'SELECT 1 WHERE (1,2) IN ((3,4),(SELECT 1,2))';
