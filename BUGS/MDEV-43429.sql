# Requires the mariadb-backup steps of the # Shell lines; ref bug report for MTR testcase
SET sql_mode='ANSI_QUOTES';
CREATE DATABASE "a-b";
CREATE TABLE "a-b".t1 (a INT);
# Shell: mariadb-backup --backup --databases=a-b --target-dir=b1
# Shell: mariadb-backup --backup --databases-exclude=a-b --target-dir=b2
# Shell: ls b1 b2
#CLI: b1 has no a@002db directory, and the backup log has "Skipping db: ./a@002db" and "completed OK!"; b2 has a@002db; expected a@002db in b1 and not in b2
#ERR: - (no error)
