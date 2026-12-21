# MaxScale required: readwritesplit with a master and a slave under mariadbmon; run the first line on the master, the rest through MaxScale in one session with --force
CREATE SEQUENCE s1;
CREATE TEMPORARY SEQUENCE s2;
SELECT NEXTVAL(s2);
SELECT start_value FROM s2;
SHOW CREATE SEQUENCE s2;
CREATE TEMPORARY SEQUENCE s1 START WITH 100;
SELECT NEXTVAL(s1);
SELECT start_value FROM s1;
#CLI: 1, ERROR 1146 (42S02): Table 'test.s2' doesn't exist twice, 100, then 1; expected 1, 1, the CREATE SEQUENCE text, 100 and 100
#ERR: - (no error)
