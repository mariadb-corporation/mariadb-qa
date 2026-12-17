# Requires MTR & two connections: KILL QUERY the INSERT while it is in the state 'Repair by sorting'; ref bug report for MTR testcase
CREATE TABLE t1 (a INT, KEY(a)) ENGINE=Aria;
INSERT INTO t1 SELECT seq FROM seq_1_to_2000000;
FLUSH TABLES;
SELECT COUNT(*) FROM t1;
#CLI: ERROR 144 (HY000): Got error '144 "Table is crashed and last repair failed"' for './test/t1'
#ERR: [Warning] Warning: Enabling keys got errno 188 on ./test/t1, retrying
#ERR: [ERROR] mariadbd: Got error '144 "Table is crashed and last repair failed"' for './test/t1'
