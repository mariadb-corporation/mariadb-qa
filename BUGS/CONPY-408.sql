# Connector/Python 2.0 required: cursor(binary=True).execute("SELECT %s", (1,)), the 'format' paramstyle
SELECT %s;
#CLI: You have an error in your SQL syntax; check the manual that corresponds to your MariaDB server version for the right syntax to use near '%s' (errno: 1064, sqlstate: 42000); expected [(1,)], as Connector/Python 1.1.15 gives
#ERR: - (no error)
