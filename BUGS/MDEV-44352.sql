# Requires MTR: kill -9 the server after the second INSERT, then restart it before the REPAIR TABLE; ref bug report for MTR testcase
CREATE TABLE t (c GEOMETRY NOT NULL, SPATIAL(c)) ENGINE=MyISAM;
INSERT INTO t VALUES (POINT(1,1));
LOCK TABLE t WRITE;
INSERT INTO t VALUES (POINT(1,1)),(POINT(1,1));
REPAIR TABLE t;

# Requires the myisampack and myisamchk steps of the # Shell lines; ref bug report for MTR testcase
CREATE TABLE t (c GEOMETRY NOT NULL, SPATIAL(c)) ENGINE=MyISAM;
INSERT INTO t SELECT POINT(1,1) FROM seq_1_to_100;
FLUSH TABLES;
# Shell: myisampack <datadir>/test/t
# Shell: myisamchk --unpack <datadir>/test/t
