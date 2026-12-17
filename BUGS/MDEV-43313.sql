CREATE SERVER s1 FOREIGN DATA WRAPPER mysql OPTIONS (HOST 'localhost');
EXECUTE IMMEDIATE CONCAT("CREATE SERVER s2 FOREIGN DATA WRAPPER mysql OPTIONS (HOST '", REPEAT('h', 1100), "')");
FLUSH PRIVILEGES;
DROP SERVER s1;
#CLI: FLUSH PRIVILEGES gives ERROR 1105 (HY000): Unknown error, then DROP SERVER s1 gives ERROR 1477 (HY000): The foreign server name you are trying to reference does not exist; expected both to succeed
#ERR: - (no error)
