# mysqld options required for replay: --max_allowed_packet=1073741824
SET @n= REPEAT(_latin1'a', 1073741824);
SELECT COLUMN_LIST(COLUMN_CREATE(@n, 1));
#CLI: returns `a`; expected ERROR 1921 (22007): Illegal value used as argument of dynamic column function
#ERR: - (no error)
