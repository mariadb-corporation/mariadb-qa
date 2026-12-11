CREATE TABLE t0 ( c2 BIT(7), UNIQUE (c2)) ;
INSERT  INTO t0 (c2) VALUES (b'1100011');
INSERT INTO t0 (c2) VALUES (b'0010110');
SELECT c2 AS ca1 FROM t0 WHERE (NOT (('9') >= (c2)));
SELECT SUM(count) FROM (SELECT ((NOT (('9') >= (c2)))) IS TRUE AS count FROM t0) AS ta_norec;
#CLI: one row (b'1100011'); expected two rows, as the SUM() query gives 2
#ERR: - (no error)

CREATE TABLE t1 (pk INT PRIMARY KEY, f BIT(1), KEY (f));
INSERT INTO t1 VALUES (1, 0), (2, 1), (3, 0);
SELECT COUNT(*) FROM t1 WHERE f = '0';
#CLI: 0; expected 2 (as with IGNORE INDEX (f))
#ERR: - (no error)
