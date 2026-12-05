# Requires --log-bin=master-bin --binlog-format=ROW --max-allowed-packet=1G --plugin-load-add=ha_blackhole
CREATE TABLE t1 (a LONGBLOB) ENGINE=BLACKHOLE;
INSERT INTO t1 SELECT REPEAT('a', 104857600) FROM seq_1_to_42;
SHOW BINARY LOGS;
SELECT BINLOG_GTID_POS('master-bin.000003', 4404025095);
#CLI: NULL; expected 0-100-3
#ERR: - (no error)
