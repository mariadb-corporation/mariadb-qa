CREATE GLOBAL TEMPORARY TABLE g (a INT) ON COMMIT PRESERVE ROWS;
INSERT INTO g VALUES (1);
SELECT variable_name FROM information_schema.session_variables WHERE variable_name='autocommit' AND (SELECT COUNT(*) FROM g) = 1;
SHOW VARIABLES WHERE variable_name='autocommit' AND (SELECT COUNT(*) FROM g) = 1;
SHOW VARIABLES WHERE variable_name='autocommit' AND (SELECT COUNT(*) FROM g) = 0;
#CLI: the first SHOW VARIABLES returns no row and the second returns autocommit ON (the subquery reads the empty definition); the SELECT from information_schema returns the row
#ERR: - (no error)
