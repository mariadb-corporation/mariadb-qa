# Requires the old-format UUID table: copy mariadb-test/plugin/type_uuid/type_uuid/std_data/mdev-29959.frm, .MYI and .MYD to data/test/t1.frm, .MYI and .MYD
SELECT COUNT(*) FROM t1 WHERE a < CAST('50001234-5566-0777-0888-99aabbccddee' AS UUID);
#CLI: 1 on an optimized build; expected 38 (as with IGNORE INDEX (a)); a debug build asserts
#ERR: Assertion `field->type_handler() == this' failed (debug build)

# Requires the old-format UUID table, as above
SELECT COUNT(*) FROM t1 WHERE a <=> CAST(NULL AS UUID);
#CLI: 0; expected 8 (as with IGNORE INDEX (a))
#ERR: - (no error)

CREATE TABLE t1 (a INET4, KEY (a));
INSERT INTO t1 VALUES ('1.2.3.4'), ('1.2.3.5');
SELECT COUNT(*) FROM t1 WHERE a = CAST('::ffff:1.2.3.4' AS INET6);
#CLI: 0; expected 1 (as with IGNORE INDEX (a))
#ERR: - (no error)
