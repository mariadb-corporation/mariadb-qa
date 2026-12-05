# MaxScale required: readwritesplit with a primary and a replica, both with log_bin; SHOW BINLOG STATUS through MaxScale goes to the replica
SHOW MASTER STATUS;
SHOW BINLOG STATUS;
#CLI: the File and Position of the replica; expected those of the primary, as SHOW MASTER STATUS gives
#ERR: - (no error)
