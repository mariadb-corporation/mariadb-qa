# Requires /tmp/t1.txt with 2147483648 zero bytes and one byte 'b': truncate -s 2147483648 /tmp/t1.txt; printf b >> /tmp/t1.txt
CREATE TABLE t1 (a LONGBLOB) ENGINE=InnoDB;
LOAD DATA INFILE '/tmp/t1.txt' INTO TABLE t1 CHARACTER SET binary (a);
SELECT LENGTH(a) AS l FROM t1 GROUP BY l;
#CLI: 2147483647; expected 2147483649
#ERR: [Warning] InnoDB: Tuple size is very big: 2.000GiB
