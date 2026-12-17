SET SESSION group_concat_max_len= 1048576;
SELECT GROUP_CONCAT(CONCAT(seq, ' AS c', seq)) INTO @l FROM seq_1_to_10000;
EXECUTE IMMEDIATE CONCAT('SELECT COUNT(*) FROM (SELECT ', @l, ') d');
#CLI: 1, in 0.49 s; expected about 0.12 s, 4 times the 30 ms of a derived table of 2500 columns
#ERR: - (no error)
