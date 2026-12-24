# Requires the mariadb-backup steps of the # Shell lines; ref bug report for MTR testcase
CREATE TABLE t (c LONGBLOB) ENGINE=InnoDB;
INSERT INTO t VALUES (REPEAT('a',5000000));
# Shell: mariadb-backup --backup --target-dir=backup
# Shell: mariadb-backup --prepare --export --use-memory=5M --target-dir=backup
