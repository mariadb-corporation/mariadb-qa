# MaxScale required: readwritesplit with transaction_replay=true, a primary and a replica under mariadbmon; run a switchover after INSERT INTO t1 VALUES (2) while the session waits, then the rest
CREATE TABLE t1 (c1 INT) ENGINE=InnoDB;
BEGIN;
INSERT INTO t1 VALUES (1);
COMMIT AND CHAIN;
INSERT INTO t1 VALUES (2);
INSERT INTO t1 VALUES (3);
COMMIT;
SELECT GROUP_CONCAT(c1 ORDER BY c1) FROM t1;
#CLI: ERROR 1927 (70100): Transaction checksum mismatch encountered when replaying transaction, and t1 holds 1,2; expected 1,2,3
#ERR: - (no error)
