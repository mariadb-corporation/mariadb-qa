INSTALL SONAME 'ha_spider';
SET spider_same_server_link=1;
SET GLOBAL spider_same_server_link=1;
CREATE SERVER srv FOREIGN DATA WRAPPER MYSQL OPTIONS (SOCKET '../socket.sock', DATABASE 'test', USER 'root');
CREATE TABLE r0 (id INT, a INT, b INT);
CREATE TABLE r1 (id INT, a INT, b INT);
CREATE TABLE t1 (id INT, a INT, b INT) ENGINE=SPIDER COMMENT='wrapper "mysql", srv "srv"' PARTITION BY HASH (id) (PARTITION p0 COMMENT='table "r0"', PARTITION p1 COMMENT='table "r1"');
INSERT INTO t1 VALUES (1, 1, 0), (2, 1, 0), (3, 0, 1), (4, 0, 1);
SELECT COUNT(*) FROM t1 WHERE a = 1 OR b = 1;
SELECT SUM(id) FROM t1 WHERE a = 1 OR b = 1;
#CLI: the first SELECT gives 0; expected 4. The second gives NULL; expected 10
#ERR: - (no error)
