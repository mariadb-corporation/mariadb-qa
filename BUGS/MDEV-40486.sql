CREATE TABLE t (a TEXT) AS SELECT '[1]' AS a;
CREATE TABLE tt AS SELECT VEC_FROMTEXT(a) AS f FROM t;
DROP TABLE t, tt;

SET NAMES utf8mb4;
WITH RECURSIVE r(c1,c2) AS (SELECT 1, VEC_FROMTEXT('[1,1]') UNION ALL SELECT c1+1, c2 FROM r WHERE c1 < 3) SELECT c1 FROM r;
#CLI: 1, 2, 3; builds before the fix give ERROR 1292 (22007): Incorrect vector value ... for column c2
#ERR: - (no error)
