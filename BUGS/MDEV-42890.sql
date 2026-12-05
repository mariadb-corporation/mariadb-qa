# Requires /tmp/j.txt of 2147483650 bytes: perl -e 'my $s= "a" x 1048576; print "\""; print $s for 1..2048; print "\""' > /tmp/j.txt
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/j.txt' INTO TABLE t1 CHARACTER SET utf8mb4 (@j) SET a=1;
SELECT JSON_CONTAINS(@j, @j);

# Requires /tmp/j.txt of 2147483650 bytes: perl -e 'my $s= "a" x 1048576; print "\""; print $s for 1..2048; print "\""' > /tmp/j.txt
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/j.txt' INTO TABLE t1 CHARACTER SET utf8mb4 (@j) SET a=1;
SELECT JSON_OVERLAPS(@j, @j);
