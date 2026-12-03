# Requires /tmp/b.txt of 2147483649 bytes: perl -e 'print "a" x 1048576 for 1..2048; print "b"' > /tmp/b.txt
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/b.txt' INTO TABLE t1 CHARACTER SET binary (@b) SET a=1;
SELECT @b LIKE '%aaab%';
#CLI: 0; expected 1
#ERR: - (no error)

# Requires /tmp/b.txt of 2147483649 bytes: perl -e 'print "a" x 1048576 for 1..2048; print "b"' > /tmp/b.txt
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/b.txt' INTO TABLE t1 CHARACTER SET binary (@b) SET a=1;
SELECT @b RLIKE 'b';
#CLI: 0; expected 1
#ERR: - (no error)

# Requires /tmp/b.txt of 2147483649 bytes: perl -e 'print "a" x 1048576 for 1..2048; print "b"' > /tmp/b.txt
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/b.txt' INTO TABLE t1 CHARACTER SET binary (@b) SET a=1;
SELECT LENGTH(SUBSTRING_INDEX(@b,'b',-1)), LENGTH(SUBSTRING_INDEX(@b,'b',1));
SELECT LENGTH(REPLACE(@b,'b','c')), HEX(RIGHT(REPLACE(@b,'b','c'),1));
#CLI: 2147483649, 2147483649; expected 0, 2147483648
#CLI: 2147483649, 62; expected NULL with warning 1301
#ERR: - (no error)
