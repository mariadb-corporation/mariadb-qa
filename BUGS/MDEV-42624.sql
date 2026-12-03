SET NAMES utf8mb4;
CREATE DATABASE db1;
USE db1;
SET @bs = CHAR(92);
SET @escaped = CONCAT('{"', @bs, 'u006B":"A"}');
SET @plain = '{"k":"A"}';
SET @escaped_unicode = CONCAT('{"', @bs, 'u00E4":"A"}');
SELECT JSON_KEYS(@escaped) AS keys_escaped, JSON_KEYS(@plain) AS keys_plain;
SELECT JSON_EXTRACT(@escaped, '$.k') AS extract_escaped, JSON_EXTRACT(@plain, '$.k') AS extract_plain;
SELECT JSON_VALUE(@escaped, '$.k') AS value_escaped, JSON_VALUE(@plain, '$.k') AS value_plain;
SELECT JSON_CONTAINS_PATH(@escaped, 'one', '$.k') AS path_escaped, JSON_CONTAINS_PATH(@plain, 'one', '$.k') AS path_plain;
SELECT JSON_SEARCH(@escaped, 'one', 'A') AS search_escaped, JSON_SEARCH(@plain, 'one', 'A') AS search_plain;
SELECT JSON_EQUALS(@escaped, @plain) AS documents_equal;
SELECT JSON_KEYS(@escaped_unicode) AS keys_escaped_unicode, JSON_EXTRACT(@escaped_unicode, '$."ä"') AS extract_escaped_unicode, JSON_VALUE(@escaped_unicode, '$."ä"') AS value_escaped_unicode, JSON_CONTAINS_PATH(@escaped_unicode, 'one', '$."ä"') AS path_escaped_unicode;
SET @escaped_number = CONCAT('{"', @bs, 'u006B":1}');
SELECT JSON_SCHEMA_VALID('{"type":"object","properties":{"k":{"type":"number"}},"required":["k"]}', @escaped_number) AS schema_escaped_k, JSON_SCHEMA_VALID('{"type":"object","properties":{"k":{"type":"number"}},"required":["k"]}', '{"k":1}') AS schema_plain_k;
SELECT JSON_OBJECT_TO_ARRAY(@escaped) AS object_to_array, JSON_KEY_VALUE(@escaped, '$') AS key_value;
#CLI: extract_escaped NULL, path_escaped 0, schema_escaped_k 0; expected "A", 1, 1
#ERR: - (no error)

SELECT JSON_EXTRACT('{"\\u006B":"A"}', '$.k') AS extract_escaped, JSON_VALUE('{"\\u006B":"A"}', '$.k') AS value_escaped;
#CLI: NULL A; expected "A" A
#ERR: - (no error)

SELECT COUNT(*) FROM JSON_TABLE('{"\\u0061": [10, 20]}', '$.a[*]' COLUMNS (c INT PATH '$')) AS jt;
#CLI: 0; expected 2
#ERR: - (no error)

SELECT JSON_EXTRACT('{"a": 1}', '$."\\u0061"');
#CLI: NULL; expected 1
#ERR: - (no error)
