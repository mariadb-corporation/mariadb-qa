# mysqld options required for replay:  --plugin-load-add=debug_key_management.so --plugin-maturity=unknown
SET GLOBAL debug_key_management_version=0;
SET GLOBAL innodb_encrypt_tables=ON;
SET GLOBAL innodb_encryption_threads=1;
SELECT SLEEP(5);

# mysqld options required for replay:  --plugin-load-add=debug_key_management.so --plugin-maturity=unknown
SET GLOBAL debug_key_management_version=0;
CREATE TABLE t (c INT) ENGINE=InnoDB ENCRYPTED=YES;
FLUSH TABLES t FOR EXPORT;
