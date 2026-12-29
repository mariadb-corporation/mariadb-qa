# Requires the myisampack, myisamchk and truncate steps of the # Shell lines; ref bug report for MTR testcase
CREATE TABLE t (c INT, KEY(c), KEY(c)) ENGINE=MyISAM;
INSERT INTO t VALUES (1);
FLUSH TABLES;
# Shell: myisampack -f <datadir>/test/t
# Shell: myisamchk --recover --quick <datadir>/test/t
# Shell: truncate -s 1024 <datadir>/test/t.MYI
CHECK TABLE t;
SET myisam_repair_threads=2;
SELECT * FROM t;

# Requires the myisampack and myisamchk steps of the # Shell lines; ref bug report for MTR testcase
CREATE TABLE t (c INT, KEY(c), KEY(c)) ENGINE=MyISAM;
INSERT INTO t VALUES (1);
FLUSH TABLES;
# Shell: myisampack -f <datadir>/test/t
# Shell: myisamchk --parallel-recover <datadir>/test/t

# Requires the aria_pack and aria_chk steps of the # Shell lines; ref bug report for MTR testcase
CREATE TABLE t (c INT, KEY(c), KEY(c)) ENGINE=Aria;
INSERT INTO t VALUES (1);
FLUSH TABLES;
# Shell: aria_pack -f <datadir>/test/t
# Shell: aria_chk --parallel-recover <datadir>/test/t
