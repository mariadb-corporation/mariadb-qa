# mysqld options required for replay:  --plugin-load-add=debug_key_management.so --debug-key-management-version=2 --innodb-encrypt-log
SET GLOBAL innodb_log_archive=ON;
