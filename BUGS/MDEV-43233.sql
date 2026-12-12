# A second connection as the long user is required; ref bug report for MTR testcase
SET NAMES utf8mb4;
CREATE DATABASE d1;
CREATE TABLE d1.t1 (a INT);
CREATE USER '€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€'@localhost;
GRANT SELECT ON d1.* TO '€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€'@localhost;
#CLI: as that user, SELECT * FROM d1.t1 gives ERROR 1142 (42000): SELECT command denied; expected an empty result
#ERR: - (no error)
