CREATE TABLE t1 (a INT) PARTITION BY LIST (a) (PARTITION p1 VALUES IN (1, 2), PARTITION pd DEFAULT);
INSERT INTO t1 VALUES (1), (2);
ALTER TABLE t1 REORGANIZE PARTITION p1 INTO (PARTITION p1 VALUES IN (1));
#CLI: ERROR 1863 (HY000): Found a row in wrong partition (0 != 1) a:2
#ERR: [ERROR] Table '                                                                                                                                                                                              t1' corrupted: row in wrong partition: (0 != 1) a:2Please REPAIR the table!
