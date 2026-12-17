# Requires a second connection; ref bug report for MTR testcase. The second connection runs the last SELECT
CREATE TABLE t1 (a INT) ENGINE=InnoDB;
DELIMITER $$
CREATE FUNCTION f1() RETURNS INT BEGIN XA COMMIT 'x'; RETURN 1; END$$
DELIMITER ;
XA START 'x';
INSERT INTO t1 VALUES (1);
XA END 'x';
XA PREPARE 'x';
SELECT f1();
INSERT INTO t1 VALUES (2);
SELECT COUNT(*) FROM t1;
#CLI: SELECT f1() gives 1 and the second INSERT gives Query OK, but SELECT COUNT(*) in the second connection gives 1; expected 2. The second row is lost when the first connection ends
#ERR: - (no error)

CREATE TABLE t1 (a INT) ENGINE=InnoDB;
DELIMITER $$
CREATE FUNCTION f2() RETURNS INT BEGIN XA ROLLBACK 'x'; RETURN 1; END$$
DELIMITER ;
XA START 'x';
INSERT INTO t1 VALUES (1);
XA END 'x';
XA PREPARE 'x';
SELECT f2();

CREATE TABLE t2 (a INT) ENGINE=InnoDB;
DELIMITER $$
CREATE TRIGGER tr BEFORE INSERT ON t2 FOR EACH ROW BEGIN XA END 'x'; XA COMMIT 'x' ONE PHASE; END$$
DELIMITER ;
XA START 'x';
INSERT INTO t2 VALUES (1);
