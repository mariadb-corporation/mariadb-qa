CREATE TABLE t1 (a INT) CONNECTION='s';
#CLI: ERROR 1911 (HY000): Unknown option 'CONNECTION'; expected the table to be created, as on 11.8 and older, whose dumps have this statement
#ERR: - (no error)
