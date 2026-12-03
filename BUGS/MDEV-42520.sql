CREATE TABLE t1 (a INT);
INSERT INTO t1 VALUES (1),(2);
CREATE TABLE t2 (b INT, c INT);
INSERT INTO t2 VALUES (1,1),(2,2);
SET optimizer_join_limit_pref_ratio=10;
SELECT /*+ JOIN_SUFFIX(t2) */ t2.b FROM t2, t1 ORDER BY t2.c LIMIT 1;

CREATE TABLE t1 (a INT);
INSERT INTO t1 VALUES (1),(2);
CREATE TABLE t2 (b INT, c INT);
INSERT INTO t2 VALUES (1,1),(2,2);
SET optimizer_join_limit_pref_ratio=10;
SELECT /*+ JOIN_PREFIX(t1) */ t2.b FROM t2, t1 ORDER BY t2.c LIMIT 1;

CREATE TABLE t1 (a INT);
INSERT INTO t1 VALUES (1),(2);
CREATE TABLE t2 (b INT, c INT);
INSERT INTO t2 VALUES (1,1),(2,2);
SET optimizer_join_limit_pref_ratio=10;
SELECT /*+ JOIN_ORDER(t1, t2) */ t2.b FROM t2, t1 ORDER BY t2.c LIMIT 1;

CREATE TABLE t1 (a INT);
INSERT INTO t1 VALUES (1),(2);
CREATE TABLE t2 (b INT, c INT);
INSERT INTO t2 VALUES (1,1),(2,2);
SET optimizer_join_limit_pref_ratio=10;
EXPLAIN SELECT /*+ JOIN_SUFFIX(t2) */ t2.b FROM t2, t1 ORDER BY t2.c LIMIT 1;
