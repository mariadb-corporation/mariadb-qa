CREATE TABLE t1 (a INT PRIMARY KEY, b INT, c INT, KEY (b), KEY (c)) ENGINE=InnoDB;
INSERT INTO t1 SELECT seq, seq%500, seq%20 FROM seq_1_to_40000;
FLUSH STATUS;
SELECT a FROM t1 WHERE c = 5 AND b < 100 ORDER BY a LIMIT 5;
SHOW SESSION STATUS LIKE 'Handler_read_next';
#CLI: Handler_read_next 8004; expected 4, as with optimizer_switch='rowid_filter=off' and on CS 10.11
#ERR: - (no error)
