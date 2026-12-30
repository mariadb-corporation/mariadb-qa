CREATE ROLE r;
UPDATE mysql.global_priv SET Host=UPPER(Host);
FLUSH PRIVILEGES;
SELECT * FROM information_schema.applicable_roles;

CREATE ROLE r;
CREATE USER u;
UPDATE mysql.global_priv SET Host=UPPER(Host);
FLUSH PRIVILEGES;
GRANT r TO u;

CREATE ROLE r;
UPDATE mysql.roles_mapping SET Host=UPPER(Host);
FLUSH PRIVILEGES;
REVOKE ALL PRIVILEGES, GRANT OPTION FROM root@localhost;
