# Requires /tmp/x.txt of 440000007 bytes: perl -e 'my $s= "<a/>" x 1000000; print "<r>"; print $s for 1..110; print "</r>"' > /tmp/x.txt
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/x.txt' INTO TABLE t1 CHARACTER SET latin1 (@x) SET a=1;
SELECT ExtractValue(@x, 'count(/r/a)');
