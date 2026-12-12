# Connector/Python 2.0 required: cursor(binary=True).execute("SELECT 1"), a query without parameters; read Com_stmt_execute before and after
SHOW SESSION STATUS LIKE 'Com_stmt_execute';
SELECT 1;
SHOW SESSION STATUS LIKE 'Com_stmt_execute';
#CLI: Com_stmt_execute 0 before, 0 after: the query ran through the text protocol; expected 0 before, 1 after, as Connector/Python 1.1.15 gives
#ERR: - (no error)
