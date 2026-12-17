SELECT _tis620 0xE0A1 = _tis620 0xA1E0;
CREATE TABLE t1 (a VARCHAR(32) NOT NULL, UNIQUE(a)) ENGINE=MEMORY CHARACTER SET tis620;
INSERT INTO t1 VALUES (0xE0A1),(0xA1E0);
SELECT COUNT(*) FROM t1 IGNORE INDEX (a) WHERE a = _tis620 0xE0A1;
SELECT COUNT(*) FROM t1 WHERE a = _tis620 0xE0A1;
#CLI: 1, the INSERT adds both rows, then 2 and 1; expected a duplicate key error on the INSERT
#ERR: - (no error)

CREATE TABLE t1 (a VARCHAR(32) NOT NULL, UNIQUE(a) USING HASH) ENGINE=MyISAM CHARACTER SET tis620;
INSERT INTO t1 VALUES (0xE0A1),(0xA1E0);
SELECT COUNT(*) FROM t1 WHERE a = _tis620 0xE0A1;
#CLI: the INSERT adds both rows, then 2; expected a duplicate key error on the INSERT
#ERR: - (no error)

SELECT _latin2 0x0000 = _latin2 0x0080 COLLATE latin2_czech_cs;
SELECT _latin2 0x0000 = _latin2 0x8080 COLLATE latin2_czech_cs;
SELECT _latin2 0x0000 = _latin2 0x8000 COLLATE latin2_czech_cs;
CREATE TABLE t (a VARCHAR(8) NOT NULL PRIMARY KEY) ENGINE=MEMORY CHARACTER SET latin2 COLLATE latin2_czech_cs;
INSERT INTO t VALUES (0x0000),(0x0080),(0x8000),(0x8080);
SELECT COUNT(*) FROM t WHERE a = _latin2 0x0000;
SELECT COUNT(*) FROM t IGNORE INDEX (PRIMARY) WHERE a = _latin2 0x0000;
#CLI: 1, 1 and 1, the INSERT adds all 4 rows, then 1 and 4; expected a duplicate key error on the INSERT
#ERR: - (no error)

CREATE TABLE t1 (c VARCHAR(10) CHARACTER SET latin2 COLLATE latin2_czech_cs, KEY (c) USING HASH) ENGINE=MEMORY;
INSERT INTO t1 VALUES ('a'), ('a\t');
SELECT COUNT(*) FROM t1 WHERE c = 'a';
#CLI: 1; expected 2 (as with IGNORE INDEX (c))
#ERR: - (no error)

CREATE TABLE t1 (c VARCHAR(10) CHARACTER SET latin2 COLLATE latin2_czech_cs) PARTITION BY KEY (c) PARTITIONS 7;
INSERT INTO t1 VALUES ('a'), ('a\t');
SELECT COUNT(*) FROM t1 WHERE c = 'a';
#CLI: 1; expected 2 (pruning reads p6 only)
#ERR: - (no error)
