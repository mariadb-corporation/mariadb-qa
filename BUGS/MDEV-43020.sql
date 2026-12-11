# Requires standard m/s setup, binlog_format=MIXED or STATEMENT
CREATE TABLE t1 (a INT PRIMARY KEY, b VARCHAR(50));
SET SESSION div_precision_increment= 10;
INSERT INTO t1 VALUES (1, 1/3);
SET SESSION default_week_format= 3;
INSERT INTO t1 VALUES (2, WEEK('2024-01-01'));
SET SESSION default_regex_flags= 'DOTALL';
INSERT INTO t1 VALUES (3, CONCAT('a', CHAR(10), 'b') REGEXP '^a.b$');
SELECT * FROM t1 ORDER BY a;
#CLI: 1 0.333333333, 2 0, 3 0 on the replica; expected 1 0.333333333333333333, 2 1, 3 1, as on the primary
#ERR: - (no error)
