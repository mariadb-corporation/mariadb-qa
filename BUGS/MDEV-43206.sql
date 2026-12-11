SET @save_increment= @@GLOBAL.auto_increment_increment;
CREATE SEQUENCE s1 INCREMENT BY 0 CACHE 1000000000000000;
SELECT NEXTVAL(s1);
SET GLOBAL auto_increment_increment= 65535;
FLUSH TABLES;
SELECT NEXTVAL(s1);
SELECT next_not_cached_value FROM s1;
CHECK TABLE s1;
SET GLOBAL auto_increment_increment= @save_increment;
FLUSH TABLES;
SELECT NEXTVAL(s1);
SELECT NEXTVAL(s1);
#CLI: next_not_cached_value 0, CHECK TABLE Corrupt, then NEXTVAL 0 and 1 (given before); expected values above 1000000000019896
#ERR: - (no error)
