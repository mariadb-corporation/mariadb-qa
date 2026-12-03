# Requires standard m/s setup
CREATE TABLE t1 (a INT PRIMARY KEY, b VARBINARY(64));
SET SESSION block_encryption_mode='aes-256-cbc';
INSERT INTO t1 VALUES (1, AES_ENCRYPT('abc', 'key', '1234567890123456'));
SELECT HEX(b) FROM t1;
#CLI: DB5F149A7CAF0CD275CA18C203A212C9 on the replica; expected 8764F4E96C154C362A6DC36CE6073FF3, as on the primary
#ERR: - (no error)
