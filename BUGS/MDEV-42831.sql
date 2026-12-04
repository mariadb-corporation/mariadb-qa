INSTALL SONAME 'ha_spider';
SET spider_same_server_link=1;
SET GLOBAL spider_same_server_link=1;
CREATE SERVER srv FOREIGN DATA WRAPPER MYSQL OPTIONS (SOCKET '../socket.sock', DATABASE 'test', USER 'root');
CREATE TABLE r0 (id INT, c INT);
CREATE TABLE r1 (id INT, c INT);
CREATE TABLE t1 (id INT, c INT) ENGINE=SPIDER COMMENT='wrapper "mysql", srv "srv"' PARTITION BY HASH (id) (PARTITION p0 COMMENT='table "r0"', PARTITION p1 COMMENT='table "r1"');
INSERT INTO t1 VALUES (1, 1), (2, 1), (3, 1), (4, 1), (5, 2), (6, 2);
SELECT DISTINCT c FROM t1 WHERE id > 0 ORDER BY c LIMIT 2;
#CLI: 1; expected 1, 2
#ERR: - (no error)
