SET NAMES utf8mb4;
CREATE TABLE t1 (c VARCHAR(10) COLLATE utf8mb4_bin, KEY (c));
INSERT INTO t1 VALUES ('a'), ('B'), ('A');
SELECT COUNT(*) FROM t1 WHERE c BETWEEN 'A' AND 'a';
#CLI: 1; expected 3 (as with IGNORE INDEX (c))
#ERR: - (no error)

SET NAMES utf8mb4 COLLATE utf8mb4_general_ci;
CREATE TABLE t1 (c VARCHAR(20) COLLATE utf8mb4_bin, KEY (c));
INSERT INTO t1 VALUES ('a'),('A'),('b'),('B');
SELECT COUNT(*) FROM t1 WHERE c BETWEEN 'A' AND 'a';
#CLI: 1; expected 3 (as with IGNORE INDEX (c))
#ERR: - (no error)

SET NAMES utf8mb4;
CREATE TABLE t1 (c VARCHAR(10) COLLATE utf8mb4_uca1400_as_cs, KEY (c));
INSERT INTO t1 VALUES ('a'), ('A');
SELECT COUNT(*) FROM t1 WHERE c BETWEEN 'a' AND 'A';
#CLI: 1; expected 2 (as with IGNORE INDEX (c))
#ERR: - (no error)

SET NAMES utf8mb4;
CREATE TABLE t1 (c VARCHAR(10) COLLATE utf8mb4_nopad_bin, KEY (c));
INSERT INTO t1 VALUES ('a'), ('a ');
SELECT COUNT(*) FROM t1 WHERE c BETWEEN 'a' AND 'a ';
#CLI: 1; expected 2 (as with IGNORE INDEX (c))
#ERR: - (no error)
