# Spider: CREATE SERVER points at the socket of this same server
INSTALL SONAME 'ha_spider';
SET spider_same_server_link= 1;
CREATE SERVER s1 FOREIGN DATA WRAPPER mysql OPTIONS (SOCKET '../socket.sock', DATABASE 'test', USER 'root');
CREATE TABLE t2 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
CREATE TABLE t3 (a INT PRIMARY KEY, b INT) ENGINE=InnoDB;
CREATE TABLE t1 (a INT PRIMARY KEY, b INT) ENGINE=SPIDER PARTITION BY LIST (a) (PARTITION p0 VALUES IN (1, 3) COMMENT='srv "s1", table "t2"', PARTITION p1 VALUES IN (2, 4, 6) COMMENT='srv "s1", table "t3"');
INSERT INTO t1 VALUES (1, 10);
SET spider_direct_dup_insert= 1;
INSERT INTO t1 VALUES (1, 5) ON DUPLICATE KEY UPDATE a= 6;
SELECT COUNT(*) FROM t1 WHERE a = 6;
#CLI: 0; expected 1
#ERR: - (no error)
