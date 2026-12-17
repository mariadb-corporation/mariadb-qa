SET SESSION group_concat_max_len= 1000000;
SET @b= (SELECT GROUP_CONCAT(CONCAT('IF x=', seq, ' THEN SET @r=', seq, '; END IF;') SEPARATOR ' ') FROM seq_1_to_8000);
EXECUTE IMMEDIATE CONCAT('CREATE PROCEDURE p1(x INT) BEGIN ', @b, ' END');
CALL p1(1);
#CLI: the CREATE PROCEDURE takes 5.7 s and the first CALL 6.3 s; expected about 0.6 s each, 4 times the 0.15 s of 2000 statements
#ERR: - (no error)
