INSTALL SONAME 'ha_spider';
SET spider_same_server_link=1;
SET GLOBAL spider_same_server_link=1;
CREATE SERVER srv FOREIGN DATA WRAPPER MYSQL OPTIONS (SOCKET '../socket.sock', DATABASE 'test', USER 'root');
CREATE TABLE r0 (id INT, a INT, KEY (a)) ENGINE=InnoDB;
CREATE TABLE r1 (id INT, a INT, KEY (a)) ENGINE=InnoDB;
CREATE TABLE t1 (id INT, a INT, KEY (a)) ENGINE=SPIDER COMMENT='wrapper "mysql", srv "srv"' PARTITION BY HASH (id) (PARTITION p0 COMMENT='table "r0"', PARTITION p1 COMMENT='table "r1"');
INSERT INTO t1 VALUES (2, 3), (3, 5), (4, 6);
SELECT SUM(id) FROM t1 FORCE INDEX (a) WHERE a < 2 OR a > 4;
#CLI: ERROR 1054 (42S22): Unknown column 'a' in 'ORDER BY'; expected 7
#ERR: - (no error)
