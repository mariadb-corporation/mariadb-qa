SET sql_mode= 'IGNORE_BAD_TABLE_OPTIONS';
SET @v= REPEAT('a', 30000);
EXECUTE IMMEDIATE CONCAT('CREATE TABLE t1 (a INT) ENGINE=MyISAM opt1=''', @v, ''' opt2=''', @v, ''' opt3=''', @v, '''');
