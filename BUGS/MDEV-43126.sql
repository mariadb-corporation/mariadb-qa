CREATE TABLE t1 (a INT) ENGINE=InnoDB KEY_BLOCK_SIZE=65537;
SELECT ZIP_PAGE_SIZE FROM information_schema.INNODB_SYS_TABLES WHERE NAME='test/t1';
#CLI: 1024; expected an error, as for KEY_BLOCK_SIZE=3
#ERR: - (no error)

CREATE TABLE t2 (a INT) ENGINE=MyISAM AVG_ROW_LENGTH=4294967297;
SELECT CREATE_OPTIONS FROM information_schema.TABLES WHERE TABLE_SCHEMA='test' AND TABLE_NAME='t2';
#CLI: avg_row_length=1; expected an error
#ERR: - (no error)
