DELIMITER $$
CREATE FUNCTION f1() RETURNS INT BEGIN EXECUTE IMMEDIATE 'SET @a= 1'; RETURN 1; END $$
CREATE PROCEDURE p1() BEGIN DECLARE v INT; SET v= f1(); END $$
DELIMITER ;
CALL p1();
#CLI: ERROR 1422 (HY000): Explicit or implicit commit is not allowed in stored function or trigger
#ERR: - (no error)
