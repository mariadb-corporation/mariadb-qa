CREATE DATABASE d1;
CREATE PROCEDURE d1.p1() SELECT 1;
CREATE EVENT d1.e1 ON SCHEDULE EVERY 1 YEAR DO SELECT 1;
CREATE TABLE d1.t1 (a INT);
SET max_session_mem_used=8192;
DROP DATABASE d1;
SET max_session_mem_used=DEFAULT;
SELECT COUNT(*) FROM mysql.proc WHERE db='d1';
SELECT COUNT(*) FROM mysql.event WHERE db='d1';
#CLI: 1 and 1; expected 0 and 0
#ERR: - (no error)
