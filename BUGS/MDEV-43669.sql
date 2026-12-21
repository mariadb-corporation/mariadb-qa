CREATE USER u@localhost;
EXECUTE IMMEDIATE CONCAT('DENY SELECT ON `', CHAR(1), '`.* TO u@localhost');
DROP USER u@localhost;
