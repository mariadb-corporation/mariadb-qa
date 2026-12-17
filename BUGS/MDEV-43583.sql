SET SESSION group_concat_max_len= 1048576;
SELECT GROUP_CONCAT(CONCAT('c', seq, ' INT')) INTO @c FROM seq_1_to_2000;
SELECT GROUP_CONCAT(CONCAT('c', seq)) INTO @n FROM seq_1_to_2000;
EXECUTE IMMEDIATE CONCAT('CREATE TABLE t1 (', @c, ') ENGINE=MyISAM');
INSERT INTO t1 (c1) VALUES (1);
EXECUTE IMMEDIATE CONCAT('SELECT ', @n, ' FROM t1 ORDER BY ', @n);
#CLI: one row of 2000 columns, in about 80 ms; expected about 3 ms, as the same ORDER BY by position takes
#ERR: - (no error)
