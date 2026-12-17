# mysqld options required for replay: --log-bin; copy the current binary log to /tmp/b.bin and make it readable for all (chmod 0644) before the SELECT
SELECT ORD(SUBSTRING(LOAD_FILE('/tmp/b.bin') FROM 112 FOR 1)) AS post_header_len_of_type_32;
#CLI: 30; expected 10, the post-header length of DELETE_ROWS_EVENT (type 32) in the format description event
#ERR: - (no error)
