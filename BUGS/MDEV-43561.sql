# Requires the mariadb-dump and login steps of the # Shell lines; ref bug report for MTR testcase
CREATE USER u1@localhost IDENTIFIED BY 'p1' PASSWORD EXPIRE;
# Shell: mariadb-dump --system=users | grep u1 > u1.sql
DROP USER u1@localhost;
# Shell: mariadb < u1.sql
# Shell: mariadb -u u1 -pp1 -e "SELECT 1"
#CLI: SELECT 1 gives 1; expected ERROR 1820 (HY000): You must SET PASSWORD before executing this statement
#ERR: - (no error)
