INSTALL SONAME 'ha_spider';
SET spider_same_server_link=1;
SET GLOBAL spider_same_server_link=1;
CREATE SERVER srv FOREIGN DATA WRAPPER MYSQL OPTIONS (SOCKET '../socket.sock', DATABASE 'test', USER 'root');
CREATE TABLE r0 (id INT, b INT);
CREATE TABLE r1 (id INT, b INT);
CREATE TABLE t1 (id INT, b INT) ENGINE=SPIDER COMMENT='wrapper "mysql", srv "srv"' PARTITION BY HASH (id) (PARTITION p0 COMMENT='table "r0"', PARTITION p1 COMMENT='table "r1"');
INSERT INTO t1 VALUES (1, 0), (2, 0), (3, 1);
DELETE FROM t1 WHERE b = 0;
SELECT ROW_COUNT();
#CLI: Query OK, 0 rows affected; ROW_COUNT() 0; expected 2 (the two rows are deleted)
#ERR: - (no error)
