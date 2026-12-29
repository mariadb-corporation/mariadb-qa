CREATE TABLE t1 (a INT PRIMARY KEY, b INT);
CREATE TABLE t2 (a INT PRIMARY KEY);
INSERT INTO t2 VALUES (1), (2), (3), (4);
CREATE TRIGGER t1_row AFTER INSERT OR UPDATE OR DELETE ON t1 FOR EACH ROW SET @log= CONCAT(@log, ' ', IF(INSERTING, 'I', '.'), IF(UPDATING, 'U', '.'), IF(DELETING, 'D', '.')), @raw= CONCAT(@raw, ' ', INSERTING, UPDATING, DELETING);
SET @log= '', @raw= '';
INSERT INTO t1 VALUES (10, 10), (11, 11);
SELECT @log, @raw;
SET @log= '';
INSERT INTO t1 SELECT a, a FROM t2 WHERE a <= 2;
SELECT @log;
SET @log= '';
REPLACE INTO t1 SELECT a, a FROM t2 WHERE a > 2;
SELECT @log;
SELECT 20, 20 UNION ALL SELECT 21, 21 INTO OUTFILE 't1.txt';
SET @log= '';
LOAD DATA INFILE 't1.txt' INTO TABLE t1;
SELECT @log;
SET @log= '', @raw= '';
UPDATE t1 SET b= b + 1 WHERE a >= 20;
SELECT @log, @raw;
SET @log= '';
DELETE FROM t1 WHERE a >= 20;
SELECT @log;
SET @log= '';
REPLACE INTO t1 VALUES (1, 100), (5, 5);
SELECT @log;
SET @log= '';
INSERT INTO t1 VALUES (2, 2), (6, 6) ON DUPLICATE KEY UPDATE b= b + 100;
SELECT @log;
#CLI: @raw gives 000 for each row, and @log gives '... ...' for LOAD DATA; expected 100 and 010 in @raw, and 'I.. I..' for LOAD DATA
#ERR: - (no error)

CREATE TABLE t4 (a INT, s DATE, e DATE, PERIOD FOR p(s, e));
CREATE TRIGGER t4_row AFTER INSERT OR UPDATE OR DELETE ON t4 FOR EACH ROW SET @log= CONCAT(@log, ' ', IF(INSERTING, 'I', '.'), IF(UPDATING, 'U', '.'), IF(DELETING, 'D', '.'));
INSERT INTO t4 VALUES (1, '2020-01-01', '2021-01-01'), (2, '2020-01-01', '2021-01-01');
SET @log= '';
UPDATE t4 FOR PORTION OF p FROM '2020-04-01' TO '2020-07-01' SET a= 10 WHERE a = 1;
SELECT @log;
SET @log= '';
DELETE FROM t4 FOR PORTION OF p FROM '2020-04-01' TO '2020-07-01' WHERE a = 2;
SELECT @log;
#CLI: @log gives '.U. .U. .U.' and '..D ..D ..D'; expected 'I.. I.. .U.' and 'I.. I.. ..D'
#ERR: - (no error)

CREATE TABLE t3 (a INT PRIMARY KEY, b INT);
CREATE TABLE t3_log (seen VARCHAR(2));
INSERT INTO t3 VALUES (1, 1), (2, 2);
CREATE TRIGGER t3_row AFTER INSERT OR UPDATE ON t3 FOR EACH ROW INSERT INTO t3_log VALUES (CONCAT(IF(INSERTING, 'I', '.'), IF(UPDATING, 'U', '.')));
UPDATE t3 SET b= b + 1;
SELECT seen FROM t3_log;
#CLI: seen gives 'I.' twice; expected '.U' twice
#ERR: - (no error)

CREATE TABLE t5 (a INT);
CREATE TRIGGER t5_row AFTER INSERT OR DELETE ON t5 FOR EACH ROW SET @nul= CONCAT(@nul, ' ', OLD.a IS NULL, NEW.a IS NULL, '/', COALESCE(OLD.a, 'n'), COALESCE(NEW.a, 'n'));
SET @nul= '';
INSERT INTO t5 VALUES (7);
DELETE FROM t5;
SELECT @nul;
#CLI: @nul gives '00/n7 00/7n'; expected '10/n7 01/7n'
#ERR: - (no error)

CREATE TABLE t6 (a INT PRIMARY KEY, b INT);
INSERT INTO t6 VALUES (1, 1);
CREATE PROCEDURE p6(o INT, INOUT x INT) SET x= IF(o IS NULL, x, 999);
CREATE TRIGGER t6_row BEFORE INSERT OR DELETE ON t6 FOR EACH ROW CALL p6(OLD.a, NEW.b);
REPLACE INTO t6 VALUES (1, 100);
SELECT * FROM t6;
#CLI: the row is 1 999; expected 1 100
#ERR: - (no error)

CREATE TABLE t7 (a INT PRIMARY KEY, d DATE, i INET6);
CREATE TRIGGER t7_row AFTER INSERT OR DELETE ON t7 FOR EACH ROW SET @acc= CONCAT(@acc, ' ', COALESCE(DATE_FORMAT(OLD.d, '%Y'), 'n'), ',', COALESCE(DATE_FORMAT(NEW.d, '%Y'), 'n'), ',', COALESCE(OLD.i, '::ff'), ',', COALESCE(NEW.i, '::ff'));
SET @acc= '';
INSERT INTO t7 VALUES (1, '2001-01-01', '::1');
REPLACE INTO t7 VALUES (1, '2003-03-03', '::3');
DELETE FROM t7;
SELECT @acc;
#CLI: the first event of the REPLACE gives '2001,2003,::1,::3'; expected '2001,n,::1,::ff'
#ERR: - (no error)

# Requires MTR: run the second INSERT and the SELECT in a second connection; ref bug report for MTR testcase
CREATE TABLE t1 (a INT PRIMARY KEY, b INT);
CREATE TRIGGER t1_row AFTER INSERT OR UPDATE OR DELETE ON t1 FOR EACH ROW SET @log= CONCAT(@log, ' ', IF(INSERTING, 'I', '.'), IF(UPDATING, 'U', '.'), IF(DELETING, 'D', '.'));
SET @log= '';
INSERT INTO t1 VALUES (10, 10), (11, 11);
SET @log= '';
INSERT INTO t1 VALUES (40, 40), (41, 41);
SELECT @log;
#CLI: @log gives '... ...' in the second connection; expected 'I.. I..'
#ERR: - (no error)

CREATE TABLE t8 (a INT PRIMARY KEY, d DATE);
CREATE TRIGGER t8_row AFTER INSERT OR DELETE ON t8 FOR EACH ROW SET @y= COALESCE(YEAR(OLD.d), 'n');
INSERT INTO t8 VALUES (1, '2001-01-01');

CREATE TABLE t (c INT, v INT AS (c) UNIQUE);
CREATE PROCEDURE p(OUT o INT) SET o=2;
CREATE TRIGGER tr BEFORE UPDATE OR DELETE ON t FOR EACH ROW CALL p(NEW.c);
REPLACE INTO t (c) VALUES (1),(1);
DELETE FROM t;
