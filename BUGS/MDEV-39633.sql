SET @obj_value = '{"outer":{"x":"ok"}}';
SET @obj_schema_ref = '{"type":"object","properties":{"outer":{"type":"object","properties":{"x":{"type":"string"}},"required":["x"]}},"required":["outer"]}';
SET @schema_additional = '{"type":"object","additionalProperties":{"type":"object","properties":{"x":{"type":"string"}},"required":["x"]}}';
SET @schema_uneval_props = '{"type":"object","unevaluatedProperties":{"type":"object","properties":{"x":{"type":"string"}},"required":["x"]}}';
SELECT JSON_SCHEMA_VALID(@schema_additional, @obj_value) AS observed, JSON_SCHEMA_VALID(@obj_schema_ref, @obj_value) AS reference_result;
SELECT JSON_SCHEMA_VALID(@schema_uneval_props, @obj_value) AS observed, JSON_SCHEMA_VALID(@obj_schema_ref, @obj_value) AS reference_result;
#CLI: 0 1 and 0 1; expected 1 1 and 1 1
#ERR: - (no error)

SET @doc= CONCAT(REPEAT('{"a": ', 24), '1', REPEAT('}', 24));
SET @additional= CONCAT(REPEAT('{"additionalProperties": ', 12), '{}', REPEAT('}', 12));
SET @pattern= CONCAT(REPEAT('{"patternProperties": {"a": ', 12), '{}', REPEAT('}}', 12));
SET @properties= CONCAT(REPEAT('{"properties": {"a": ', 12), '{}', REPEAT('}}', 12));
SELECT JSON_SCHEMA_VALID(@properties, @doc);
SELECT JSON_SCHEMA_VALID(@additional, @doc);
SELECT JSON_SCHEMA_VALID(@pattern, @doc);
#CLI: 1, 1 and 1 in 0.1 ms, 0.5 s and 1.6 s; expected about 0.1 ms each
#ERR: - (no error)
