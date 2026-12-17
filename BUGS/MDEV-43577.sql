# Requires a second connection; ref bug report for MTR testcase. The second connection runs the SELECT NEXTVAL(s1) and the SELECT SETVAL(s1, 100)
CREATE SEQUENCE s1 NOCACHE ENGINE=InnoDB;
LOCK TABLES s1 READ;
SELECT NEXTVAL(s1);
SELECT SETVAL(s1, 100);
SELECT next_not_cached_value FROM s1;
UNLOCK TABLES;
#CLI: in the second connection, SELECT NEXTVAL(s1) gives 1 and SELECT SETVAL(s1, 100) gives 100 at once, where both wait and fail with ERROR 1205 (HY000) with lock_wait_timeout=1; the first connection then reads next_not_cached_value 101, expected 1
#ERR: - (no error)
