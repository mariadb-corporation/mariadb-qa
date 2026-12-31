# Requires MTR & multiple connections, with --log_bin; ref bug report for MTR testcase
CREATE SEQUENCE s;
CREATE GLOBAL TEMPORARY TABLE g LIKE s;
SELECT NEXTVAL(g);
SELECT NEXTVAL(g);
SHOW BINLOG EVENTS;
#CLI: the second connection's NEXTVAL(g) returns 2 instead of 1, and each NEXTVAL writes Table_map + Write_rows events for test.g to the binary log
#ERR: - (no error)
