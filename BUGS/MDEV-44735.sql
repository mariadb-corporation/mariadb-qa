CREATE USER u@localhost;
UPDATE mysql.global_priv SET Priv='{"plugin":null}' WHERE User='u';
ALTER USER u@localhost;
