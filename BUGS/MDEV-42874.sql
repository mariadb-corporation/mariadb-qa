CREATE TABLE t1 (a INT) WITH SYSTEM VERSIONING;
CREATE VIEW v1 AS SELECT * FROM t1 FOR SYSTEM_TIME ALL;
REPAIR VIEW v1;
#CLI: test.v1 repair Error Table 't1' was locked with a READ lock and can't be updated; test.v1 repair error Corrupt; expected test.v1 repair status OK
#ERR: - (no error)
