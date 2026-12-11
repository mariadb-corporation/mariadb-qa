# Connector/C required: one prepared statement for both SELECTs, executed twice through the binary protocol, and its result metadata read after each execute
SET NAMES utf8mb4;
CREATE TABLE t1 (a VARCHAR(10) CHARACTER SET utf8mb4);
INSERT INTO t1 VALUES (_utf8mb4 0xC3A9);
SELECT a FROM t1;
SET character_set_results= latin1;
SELECT a FROM t1;
#CLI: the second execute gives the byte e9 with charsetnr 224 and length 40 in the result metadata; expected charsetnr 8 and length 10, as for the same SELECT prepared again
#ERR: - (no error)
