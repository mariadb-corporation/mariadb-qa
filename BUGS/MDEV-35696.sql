SET aria_repair_threads=4;
CREATE TABLE t (a VARCHAR(1), b TINYBLOB) ENGINE=Aria ROW_FORMAT=DYNAMIC;
INSERT INTO t VALUES ('c','xxxxxxxxxxxxxxxx'),('b','n'),('a','x'),('p','p'),('s','n'),('u','5'),('n','n'),('g','m'),('s','n'),('n','x'),('f','7'),('n','9'),('i','0'),('z','n'),('i','v'),('r','n'),('p','e'),('e','x'),('n','x'),('f','7'),('f','x'),('n','x'),('o','a'),('h','n'),('o','n'),('x','5'),('n','m'),('e','n'),('n','r'),('x','x'),('n','s'),('x','8'),('m','r'),('x','x'),('u','n'),('w','c'),('n','n'),('n','c'),('w','x'),('e','d'),('i','1'),('o','3'),('c','n'),('c','x'),('r','x'),('o','n'),('e','s'),('l','n'),('n','n'),('n','s'),('n','s'),('n','x'),('n','u'),('m','n'),('z','x'),('n','4'),('n','x'),('a','i'),('n','1'),('b','s'),('a','n'),('n','n'),('p','1'),('n','c'),('v','n'),('r','w'),('q','s'),('n','n'),('n','x'),('n','d'),('n','x'),('u','s'),('a','x'),('a','n'),('n','x'),('s','n'),('n','x'),('i','x'),('a','n'),('x','n'),('l','x'),('r','x'),('v','x'),('q','c'),('w','n'),('s','1'),('n','p'),('i','c'),('n','e'),('x','g'),('n','n'),('e','x'),('s','n'),('n','m'),('k','1'),('z','x'),('n','1'),('u','n'),('p','i'),('e','x');
ALTER TABLE t ADD UNIQUE(a);

CREATE TABLE t1 (d BLOB) ENGINE=Aria;
INSERT INTO t1 VALUES (REPEAT('a',1000));
FLUSH TABLES;

CREATE TABLE t (c BLOB, KEY(c(1))) ENGINE=Aria ROW_FORMAT=DYNAMIC;
INSERT INTO t VALUES (REPEAT('a',100));
FLUSH TABLES;
ALTER TABLE t ENABLE KEYS;

CREATE TABLE t1 (a BLOB) ENGINE=Aria ROW_FORMAT=DYNAMIC;
INSERT INTO t1 VALUES (REPEAT('a',100));
FLUSH TABLES;

SET aria_repair_threads=2, aria_sort_buffer_size=16384;
CREATE TABLE t (a BLOB, KEY(a(2000))) ENGINE=Aria ROW_FORMAT=DYNAMIC;
INSERT INTO t SELECT REPEAT('a',5000) FROM seq_1_to_100;
