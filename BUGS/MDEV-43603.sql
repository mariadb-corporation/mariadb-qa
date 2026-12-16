CREATE USER u@localhost;
UPDATE mysql.global_priv SET Priv= JSON_SET(Priv, '$.denies', JSON_ARRAY(JSON_OBJECT('type','global','bits',0))) WHERE User='u';
DENY SELECT ON test.* TO u@localhost;
DROP USER u@localhost;
