SELECT JSON_SCHEMA_VALID('{"maxLength":1}', '"a"') AS literal_a, JSON_SCHEMA_VALID('{"maxLength":1}', '"\\u0061"') AS escaped_a;
#CLI: 1, 0; expected 1, 1
#ERR: - (no error)

SET @e= CONVERT(0x22C3A922 USING utf8mb4);
SELECT JSON_SCHEMA_VALID('{"maxLength":1}', @e) AS max_length_1, JSON_SCHEMA_VALID('{"minLength":2}', @e) AS min_length_2;
#CLI: 0, 1; expected 1, 0
#ERR: - (no error)

SET NAMES utf8mb4;
SELECT JSON_SCHEMA_VALID('{"maxLength":1}', '"é"') AS max_length_1, JSON_SCHEMA_VALID('{"minLength":2}', '"é"') AS min_length_2;
#CLI: 0, 1; expected 1, 0
#ERR: - (no error)
