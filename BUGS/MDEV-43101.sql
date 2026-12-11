SET sql_mode='NO_BACKSLASH_ESCAPES';
CREATE FUNCTION f1() RETURNS ENUM('a\','b') RETURN 'a\';
SET sql_mode=DEFAULT;
SELECT returns FROM mysql.proc WHERE name='f1';
SELECT f1(), HEX(f1());
#CLI: returns enum('a\\','b'); f1() and HEX(f1()) give '' with Warning 1265 Data truncated for column 'f1()' at row 0; expected a\ and 615C
#ERR: - (no error)
