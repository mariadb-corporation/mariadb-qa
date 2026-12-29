# Requires the two # Shell lines after the SQL, run in the basedir; ref bug report for MTR testcase
CREATE TABLE t1 (c TEXT, FULLTEXT(c)) ENGINE=MyISAM;
CREATE TABLE t2 (c TEXT, FULLTEXT(c)) ENGINE=Aria TRANSACTIONAL=0;
INSERT INTO t1 VALUES ('world');
INSERT INTO t2 VALUES ('world');
FLUSH TABLES;
# Shell: bin/myisam_ftdump data/test/t1 0
# Shell: bin/aria_ftdump data/test/t2 0
#CLI: Assertion srclen <= dstlen failed in both tools (debug); wrong word or endless loop (optimized); expected Longest word: 5 chars (world)
#ERR: - (no error)
