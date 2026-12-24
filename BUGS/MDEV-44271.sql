# Requires the mariadb-import step of the # Shell line; ref bug report for MTR testcase
CREATE TABLE words (c VARCHAR(255));
# Shell: mariadb-import --fields-terminated-by=<20000 commas> test <basedir>/mariadb-test/std_data/words.dat
SELECT COUNT(*) FROM words;
#CLI: *** stack smashing detected ***: terminated; the SELECT gives 0; expected 70
#ERR: - (no error)
