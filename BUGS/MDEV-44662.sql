# mysqld options required for replay:  --aria_pagecache_buffer_size=8M
CREATE TABLE t (c POINT NOT NULL, SPATIAL(c)) ENGINE=Aria;
INSERT INTO t VALUES (POINT(1,1));
INSERT INTO t SELECT POINT(1,1) FROM seq_1_to_100000;
