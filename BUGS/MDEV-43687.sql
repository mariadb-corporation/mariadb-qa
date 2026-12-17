# Spider: CREATE SERVER points at the socket of this same server
INSTALL SONAME 'ha_spider';
SET spider_same_server_link= 1;
CREATE SERVER s1 FOREIGN DATA WRAPPER mysql OPTIONS (SOCKET '../socket.sock', DATABASE 'test', USER 'root');
CREATE TABLE t2 (id INT PRIMARY KEY, a INT, b INT, KEY (b)) ENGINE=MyISAM;
INSERT INTO t2 SELECT seq, seq MOD 10, seq MOD 7 FROM seq_1_to_200;
CREATE TABLE t1 (id INT PRIMARY KEY, a INT, b INT, KEY (b)) ENGINE=SPIDER COMMENT='srv "s1", table "t2"';
CREATE TABLE t0 (a INT);
INSERT INTO t0 VALUES (8), (9);
SELECT COUNT(*), COUNT(DISTINCT id) FROM (SELECT t1.id FROM t1 JOIN t0 ON t1.a = t0.a WHERE t1.b IS NOT NULL LIMIT 40) AS dt;
#CLI: 40, 38; expected 40, 40
#ERR: - (no error)
