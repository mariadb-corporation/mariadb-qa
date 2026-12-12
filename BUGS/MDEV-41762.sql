CREATE TABLE t1 (a INET6, KEY (a));
INSERT INTO t1 VALUES (NULL), ('::1'), ('::2');
SELECT COUNT(*) FROM t1 WHERE a <=> 'x';
#CLI: 0; expected 1 (as with IGNORE INDEX (a))
#ERR: - (no error)

CREATE TABLE t1 (c UUID, KEY (c));
INSERT INTO t1 VALUES (NULL), ('123e4567-e89b-12d3-a456-426614174000');
SELECT COUNT(*) FROM t1 WHERE c <=> 'a';
#CLI: 0; expected 1 (as with IGNORE INDEX (c))
#ERR: - (no error)
