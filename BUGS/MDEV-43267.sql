CREATE TABLE t1 (a INT NOT NULL, b INT NOT NULL, PRIMARY KEY (a, b), KEY (b)) ENGINE=InnoDB;
INSERT INTO t1 SELECT seq DIV 10, seq FROM seq_1_to_20000;
SET SESSION group_concat_max_len= 1000000;
SET @or4= (SELECT GROUP_CONCAT(CONCAT('(a=', seq, ' AND b=', seq * 10, ')') SEPARATOR ' OR ') FROM seq_1_to_4000);
EXECUTE IMMEDIATE CONCAT('EXPLAIN SELECT * FROM t1 WHERE ', @or4);
#CLI: the EXPLAIN takes 7.4 s (range on PRIMARY); expected about 1.2 s, 4 times the 0.29 s of 1000 pairs
#ERR: - (no error)
