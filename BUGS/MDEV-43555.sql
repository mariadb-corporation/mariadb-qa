# Requires the mariadb-upgrade and mariadb-dump steps of the # Shell lines; ref bug report for MTR testcase
CREATE SERVER s1 FOREIGN DATA WRAPPER mysql OPTIONS (HOST '127.0.0.1', DATABASE 'd1', USER 'u1', PASSWORD 'p1', PORT 3307);
ALTER TABLE mysql.servers DROP COLUMN Options;
FLUSH PRIVILEGES;
# Shell: mariadb-upgrade --force
FLUSH PRIVILEGES;
SELECT Server_name, Username, Password, Options FROM mysql.servers;
SHOW CREATE SERVER s1;
# Shell: mariadb-dump --system=servers --no-data --skip-comments > s.sql
DROP SERVER s1;
# Shell: mariadb test < s.sql
SELECT Server_name, Host, Db, Username, Password, Port FROM mysql.servers;
DROP SERVER s1;
#CLI: SHOW CREATE SERVER gives OPTIONS (`host` '127.0.0.1', `database` 'd1', `username` 'u1', `port` '3307') with no PASSWORD; after the reload Username and Password are empty; expected u1 and p1
#ERR: - (no error)
