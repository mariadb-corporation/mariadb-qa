CREATE TABLE t (c CHAR(0));
SELECT '' INTO DUMPFILE 'empty.txt';
LOAD DATA INFILE 'empty.txt' IGNORE INTO TABLE t FIELDS TERMINATED BY '';
SELECT COUNT(*) FROM t;
SET max_statement_time=2;
LOAD DATA INFILE 'empty.txt' IGNORE INTO TABLE t FIELDS TERMINATED BY '' LINES TERMINATED BY '';
#CLI: ERROR 1969 (70100) at line 6: Query was interrupted: execution time limit 2.0 sec exceeded
#ERR: - (no error)
