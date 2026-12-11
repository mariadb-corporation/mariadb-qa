INSTALL SONAME 'ha_connect';
CREATE TABLE t1 (a INT NOT NULL, b INT NOT NULL, KEY (a, b)) ENGINE=CONNECT TABLE_TYPE=FIX;
INSERT INTO t1 VALUES (1, 1), (1, 5), (1, 9);
SELECT COUNT(*) FROM t1 WHERE a = 1;
DELETE FROM t1 WHERE a = 1;
SELECT COUNT(*) FROM t1;
#CLI: the first COUNT(*) is 0, the DELETE affects 0 rows and the second COUNT(*) is 3; expected 3, 3 rows deleted and 0
#ERR: - (no error)
