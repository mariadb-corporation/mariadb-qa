SELECT LENGTH(x) FROM (SELECT CAST(ABS(b'101010') AS BINARY) AS x) q;
#CLI: 1; expected 2
#ERR: - (no error)

SELECT x FROM (SELECT CAST(-0x2A AS BINARY) AS x) AS dt;
#CLI: -4; expected -42
#ERR: - (no error)

SELECT ABS(0xFFFFFFFFFFFFFFFF);
#CLI: -1; expected 18446744073709551615
#ERR: - (no error)
