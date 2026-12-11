SET NAMES utf8mb4;
CREATE TABLE c4 (c VARCHAR(20) COLLATE utf8mb4_general_nopad_ci, KEY(c)) ENGINE=InnoDB;
INSERT INTO c4 VALUES ('a'), ('a '), ('a  '), ('a   ');
SELECT concat('[',c,']') AS c, (c = 'a' COLLATE utf8mb4_bin) AS pred FROM c4 IGNORE INDEX(c);
SELECT count(*) FROM c4 WHERE c = 'a' COLLATE utf8mb4_bin;
SELECT count(*) FROM c4 IGNORE INDEX(c) WHERE c = 'a' COLLATE utf8mb4_bin;
EXPLAIN SELECT count(*) FROM c4 WHERE c = 'a' COLLATE utf8mb4_bin;
#CLI: 1; expected 4 (as with IGNORE INDEX(c))
#ERR: - (no error)

SET NAMES utf8mb4;
CREATE TABLE pl (c VARCHAR(20) COLLATE utf8mb4_general_nopad_ci, KEY(c)) ENGINE=InnoDB;
CREATE TABLE pr (c VARCHAR(20) COLLATE utf8mb4_bin, KEY(c)) ENGINE=InnoDB;
INSERT INTO pl VALUES ('a'),('a '),('a  ');
INSERT INTO pr VALUES ('a');
SELECT count(*) FROM pl JOIN pr ON pl.c = pr.c COLLATE utf8mb4_bin;
SELECT count(*) FROM pl IGNORE INDEX(c) JOIN pr IGNORE INDEX(c) ON pl.c = pr.c COLLATE utf8mb4_bin;
#CLI: 1; expected 3 (as with IGNORE INDEX(c))
#ERR: - (no error)

SET NAMES utf8mb4;
CREATE TABLE t0 (c0 VARCHAR(20) COLLATE utf8mb4_general_nopad_ci, KEY(c0));
INSERT INTO t0 VALUES ('a'), ('a ');
SELECT COUNT(*) FROM t0 WHERE c0 = 'a' COLLATE utf8mb4_bin;
#CLI: 1; expected 2 (as with IGNORE INDEX(c0))
#ERR: - (no error)

CREATE TABLE t1 (c VARCHAR(10) COLLATE utf8mb4_bin);
INSERT INTO t1 VALUES ('a'), ('b');
CREATE TABLE t2 (c VARCHAR(10) COLLATE utf8mb4_general_nopad_ci, KEY (c));
INSERT INTO t2 VALUES ('a '), ('x'), ('y');
SELECT COUNT(*) FROM t1 JOIN t2 ON t2.c = t1.c;
#CLI: 0; expected 1 (as with IGNORE INDEX (c))
#ERR: - (no error)
