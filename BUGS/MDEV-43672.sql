# Requires a data directory made by CS 10.6.28 with innodb_change_buffering=all and innodb_buffer_pool_size=6M: run the CREATE TABLE and the INSERT there, shut down, then start CS 11.4 or later on the data directory and run the rest
CREATE TABLE t1 (id INT PRIMARY KEY, a INT, b CHAR(200), KEY(b)) ENGINE=InnoDB;
INSERT INTO t1 SELECT seq, seq, CONCAT(LPAD((seq * 7919) % 100003, 7, '0'), REPEAT('x', 193)) FROM seq_1_to_41000;
SELECT COUNT(*) FROM t1 FORCE INDEX(PRIMARY);
SELECT COUNT(*) FROM t1 FORCE INDEX(b);
CHECK TABLE t1 EXTENDED;
#CLI: 41000 rows through the primary key and fewer through index b; CHECK TABLE: InnoDB: Index 'b' contains 40127 entries, should be 41000, then Corrupt
#ERR: [ERROR] InnoDB: Flagged corruption of `b` in table `test`.`t1` in CHECK TABLE; Wrong count
