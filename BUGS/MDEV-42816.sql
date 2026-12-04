# mysqld options required for replay: --max_allowed_packet=1073741824
# Requires /tmp/t1.txt with 2147483648 zero bytes and one byte 'b': truncate -s 2147483648 /tmp/t1.txt; printf b >> /tmp/t1.txt
CREATE TABLE t1 (a INT);
LOAD DATA INFILE '/tmp/t1.txt' INTO TABLE t1 CHARACTER SET binary (@b) SET a=1;
SELECT @b, @b;
#CLI: no row and no error, and the client waits (optimized build; a debug build asserts); expected the row or an error
#ERR: - (no error)
