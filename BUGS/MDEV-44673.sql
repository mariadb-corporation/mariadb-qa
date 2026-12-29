# mysqld options required for replay:  --innodb_sort_buffer_size=65536
SET innodb_strict_mode=OFF;
SELECT GROUP_CONCAT('SPACE(788) c',seq) INTO @c FROM seq_1_to_83;
EXECUTE IMMEDIATE CONCAT('CREATE TABLE t ENGINE=InnoDB ROW_FORMAT=COMPACT SELECT ',@c);
