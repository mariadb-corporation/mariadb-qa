SET NAMES utf8mb4;
CREATE OR REPLACE VIEW v1 AS SELECT N'ß' = 's' AS r, COLLATION(N'ß') AS c;
SELECT N'ß' = 's' AS r, COLLATION(N'ß') AS c;
SELECT r, c FROM v1;
#CLI: through the view r is 0 and c is utf8mb4_uca1400_ai_ci; expected 1 and utf8mb3_general_ci, as without the view
#ERR: - (no error)
