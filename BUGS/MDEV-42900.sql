# Requires MTR & Galera; ref bug report for MTR testcase
SET @d= 2;
CREATE EVENT e1 ON SCHEDULE AT NOW() + INTERVAL @d DAY DO SET @x= 1;
SELECT EVENT_NAME, STATUS FROM information_schema.EVENTS;
#CLI: node 1 gives e1 ENABLED; node 2 gives no rows, expected e1 there too
#ERR: [ERROR] Slave SQL: Error 'Incorrect AT value: 'NULL'' on query. Default database: 'test'. Query: 'CREATE DEFINER=`root`@`localhost` EVENT e1 ON SCHEDULE AT NOW() + INTERVAL @d DAY DO SET @x= 1', Internal MariaDB error code: 1525
#ERR: [Warning] WSREP: Ignoring error 'Incorrect AT value: 'NULL'' on query. Default database: 'test'. Query: 'CREATE DEFINER=`root`@`localhost` EVENT e1 ON SCHEDULE AT NOW() + INTERVAL @d DAY DO SET @x= 1', Error_code: 1525
