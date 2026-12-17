# Requires the mariadb-dump steps of the # Shell lines; ref bug report for MTR testcase
CREATE DATABASE a;
USE a;
CREATE FUNCTION f() RETURNS INT RETURN 42;
CREATE DATABASE b;
USE b;
CREATE TABLE t (id INT NOT NULL, name VARCHAR(30), PRIMARY KEY (id));
SET PATH 'a';
CREATE TRIGGER tr BEFORE INSERT ON t FOR EACH ROW SET @foo = f();
CREATE VIEW v AS SELECT f() AS foo;
CREATE FUNCTION ff() RETURNS INT RETURN f();
# Shell: mariadb-dump --routines --databases a b > d1.sql
DROP DATABASE b;
DROP DATABASE a;
# Shell: mariadb < d1.sql
SELECT b.ff();
#CLI: the load of d1.sql stops with ERROR 1305 (42000): FUNCTION b.f does not exist; SELECT b.ff() gives the same error
#ERR: - (no error)

# Requires the mariadb-dump steps of the # Shell lines; ref bug report for MTR testcase
CREATE DATABASE db1;
CREATE DATABASE lib;
CREATE FUNCTION lib.f1() RETURNS TEXT RETURN 'lib.f1';
CREATE FUNCTION db1.f1() RETURNS TEXT RETURN 'db1.f1';
SET PATH 'lib';
CREATE FUNCTION db1.f() RETURNS TEXT RETURN f1();
SET PATH DEFAULT;
SELECT db1.f();
# Shell: mariadb-dump --routines --databases db1 lib > d1.sql
DROP DATABASE db1;
DROP DATABASE lib;
# Shell: mariadb < d1.sql
SELECT db1.f();
#CLI: lib.f1 before the dump; db1.f1 after the reload; expected lib.f1
#ERR: - (no error)
