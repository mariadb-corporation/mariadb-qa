CREATE TABLE t1 (a INET6);
INSERT INTO t1 VALUES ('10::1'), ('8::1');
SELECT COUNT(*) FROM t1 WHERE a <=> '10::1' AND a <= '9::1';
#CLI: 1; expected 0 (10::1 is larger than 9::1)
#ERR: - (no error)
CREATE TABLE t2 (a INET6);
INSERT INTO t2 VALUES ('10::1');
SELECT COUNT(*) FROM t2 WHERE COALESCE(a) = '10:0::1' AND COALESCE(a) = CONCAT(a);
#CLI: 0; expected 1 (10:0::1 is 10::1)
#ERR: - (no error)
