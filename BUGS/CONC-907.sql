# Connector/C required: a prepared INSERT INTO t1 VALUES (?) with the value bound as MYSQL_TYPE_JSON through mysql_stmt_bind_param()
CREATE TABLE t1 (j JSON);
INSERT INTO t1 VALUES ('{"a": 1}');
#CLI: mysql_stmt_execute() with the MYSQL_TYPE_JSON parameter: ERROR 1210 (HY000): Incorrect arguments to mysqld_stmt_execute; expected the row to be stored
#ERR: - (no error)
