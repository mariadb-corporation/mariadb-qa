SELECT IFNULL('a', UUID());
#CLI: a random UUID, with warning 1292 Incorrect uuid value: 'a'; expected a
#ERR: - (no error)

CREATE TABLE t1 (a VARCHAR(40), b INET6);
INSERT INTO t1 VALUES ('2020-06-15', '::1');
SELECT COALESCE(a, b) FROM t1;
#CLI: ::1, the value of b, with warning 1292 Incorrect inet6 value: '2020-06-15'
#ERR: - (no error)
