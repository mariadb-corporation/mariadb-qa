# mariadb-dump required: after these lines, mariadb-dump db1 > db1.sql, then CREATE DATABASE db2 and mariadb db2 < db1.sql
CREATE DATABASE db1;
CREATE TABLE db1.t1 (a INT);
CREATE TRIGGER db1.tr1 BEFORE INSERT ON db1.t1 FOR EACH ROW SET NEW.a = NEW.a + 1;
SHOW CREATE TRIGGER db1.tr1;
#CLI: SQL Original Statement keeps TRIGGER db1.tr1 BEFORE INSERT ON db1.t1, and the load of the dump into db2 gives ERROR 1359 (HY000) Trigger 'db1.tr1' already exists; expected the trigger on db2.t1
#ERR: - (no error)
