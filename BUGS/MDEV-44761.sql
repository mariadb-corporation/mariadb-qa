# mysqld options required for replay:  --log-isam=myisam.log
CREATE TABLE t (c TEXT, FULLTEXT(c)) ENGINE=MyISAM;
INSERT INTO t VALUES ('hello');
TRUNCATE TABLE t;
