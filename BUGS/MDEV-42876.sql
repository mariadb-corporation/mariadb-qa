# Requires /tmp/t1.txt of 2148000000 bytes: perl -e 'my $s= "abcd " x 200000; print $s for 1..2148' > /tmp/t1.txt
CREATE TABLE t1 (a LONGTEXT CHARACTER SET latin1, FULLTEXT(a)) ENGINE=Aria ROW_FORMAT=PAGE TRANSACTIONAL=0;
LOAD DATA INFILE '/tmp/t1.txt' INTO TABLE t1 CHARACTER SET latin1 (a);
SELECT COUNT(*) FROM t1 WHERE MATCH(a) AGAINST('+abcd' IN BOOLEAN MODE);
#CLI: 0; expected 1
#ERR: - (no error)
