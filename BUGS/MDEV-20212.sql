# Binary protocol client required (for example Connector/C): run CALL p_out(?) as a prepared statement with the OUT parameter bound, and read the OUT parameter result set
CREATE TABLE t1 (c BIT(10));
INSERT INTO t1 VALUES (b'1010101010');
CREATE PROCEDURE p_out(OUT o BIT(10)) SET o= b'1010101010';
SELECT c FROM t1;
CALL p_out(@a);
#CLI: the OUT parameter result set of CALL p_out(?) gives the bytes 36 38 32 (the text 682) with BIT(10) metadata; expected 02 aa, as SELECT c FROM t1 gives
#ERR: - (no error)
