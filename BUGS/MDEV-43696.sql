CREATE TABLE t1 (a INT, b INT);
INSERT INTO t1 VALUES (1, 5), (2, 0), (3, 3);
SELECT a, (b, b) NOT IN ((0x05, 0x05), (0x03, 0x03)) AS r FROM t1;
SELECT a FROM t1 WHERE (b, b) NOT IN ((0x05, 0x05), (0x03, 0x03));
#CLI: a = 1 and a = 3; expected a = 2, the one row with r = 1 in the select list
#ERR: - (no error)
