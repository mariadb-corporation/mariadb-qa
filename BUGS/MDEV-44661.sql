INSERT INTO mysql.time_zone VALUES (1,'Y');
INSERT INTO mysql.time_zone_name VALUES ('a',1);
INSERT INTO mysql.time_zone_transition_type VALUES (1,0,0,0,'');
INSERT INTO mysql.time_zone_leap_second VALUES (60,1),(61,2),(62,3);
SET time_zone='a';
SELECT CAST(FROM_UNIXTIME(62) AS DATETIME);
