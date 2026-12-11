SET SESSION sql_mode = '';
SELECT DISTINCT AES_ENCRYPT('x', 'k', '', 'hkdf') AS col1;
SELECT AES_ENCRYPT('x', 'k', '', 'hkdf') AS col1 UNION SELECT AES_ENCRYPT('x', 'k', '', 'hkdf') AS col1;
#CLI: NULL, then an empty string from the UNION; expected NULL from both
#ERR: - (no error)

SET sql_mode='';
CREATE TABLE t1 (a VARCHAR(10) NOT NULL);
INSERT INTO t1 VALUES ('a');
SELECT COUNT(*) FROM t1 WHERE AES_ENCRYPT(a, 'k', '', 'hkdf') IS NULL;
#CLI: 0; expected 1
#ERR: - (no error)

SET sql_mode='';
SET block_encryption_mode='aes-128-cbc';
CREATE TABLE t1 (a VARCHAR(10) NOT NULL);
INSERT INTO t1 VALUES ('a');
SELECT COUNT(*) FROM t1 WHERE AES_ENCRYPT(a, 'k') IS NULL;
#CLI: 0; expected 1
#ERR: - (no error)
