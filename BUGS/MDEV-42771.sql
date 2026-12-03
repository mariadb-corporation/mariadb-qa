CREATE TABLE t1 (a INT DEFAULT 17.49);
#CLI: ERROR 1067 (42000): Invalid default value for 'a'; expected the table with the default 17, as on 11.8
#ERR: - (no error)
