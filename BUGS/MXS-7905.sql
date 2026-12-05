# MaxScale required: readwritesplit with transaction_replay=true, a primary and a replica under mariadbmon; send the second line as one multi-statement query, run a switchover while the session waits, then the SELECT
CREATE TABLE t1 (c1 INT) ENGINE=InnoDB;
BEGIN; INSERT INTO t1 VALUES (1); COMMIT;
SELECT COUNT(*) FROM t1;
#CLI: 2; expected 1
#ERR: - (no error)
