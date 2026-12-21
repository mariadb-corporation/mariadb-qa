# On a UBASAN build, the SELECT gives a UBSAN report for each of the six keywords
SELECT JSON_SCHEMA_VALID('{"maxItems": 2147483648}', '[1,2]') AS a, JSON_SCHEMA_VALID('{"maxLength": 2147483648}', '"ab"') AS b, JSON_SCHEMA_VALID('{"maxProperties": 2147483648}', '{"a": 1}') AS c, JSON_SCHEMA_VALID('{"minItems": 2147483648}', '[1,2]') AS d, JSON_SCHEMA_VALID('{"minLength": 2147483648}', '"ab"') AS e, JSON_SCHEMA_VALID('{"minProperties": 2147483648}', '{"a": 1}') AS f;
#CLI: a, b and c are 0, and d, e and f are 1; expected 1, 1, 1, 0, 0 and 0
#ERR: - (no error)
