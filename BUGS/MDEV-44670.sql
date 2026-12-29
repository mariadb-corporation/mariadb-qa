# mysqld options required for replay:  --lower_case_table_names=1
SET NAMES utf8mb4;
CREATE TABLE i (c INT);
RENAME TABLE i TO ı;
