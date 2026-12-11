# Connector/C required: one prepared statement SELECT c FROM t1 WHERE id = ? with STMT_ATTR_UPDATE_MAX_LENGTH, mysql_stmt_store_result() after each execute, against a server with the metadata skip (10.6 and later)
CREATE TABLE t1 (id INT PRIMARY KEY, c VARCHAR(100));
INSERT INTO t1 VALUES (1, REPEAT('a', 50)), (2, 'b');
SELECT c FROM t1 WHERE id = 1;
SELECT c FROM t1 WHERE id = 2;
#CLI: max_length of c after the second execute is 50; expected 1
#ERR: - (no error)
