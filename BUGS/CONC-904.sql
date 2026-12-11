# Connector/C required: one prepared statement for the three SELECTs, with mysql_stmt_result_metadata() after each execute
CREATE TABLE t1 (c CHAR(36));
INSERT INTO t1 VALUES ('123e4567-e89b-12d3-a456-426655440000');
SELECT * FROM t1;
ALTER TABLE t1 MODIFY c UUID;
SELECT * FROM t1;
ALTER TABLE t1 RENAME COLUMN c TO d;
SELECT * FROM t1;
#CLI: the statement metadata gives name c and data type name '' after both ALTER TABLE statements; expected data type name 'uuid', then name d
#ERR: - (no error)
