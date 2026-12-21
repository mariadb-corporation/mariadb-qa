# Needs --performance-schema
CHANGE MASTER TO MASTER_HOST='hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh', MASTER_USER='uuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuuu';
SELECT LENGTH(HOST), LENGTH(USER) FROM performance_schema.replication_connection_configuration;
#CLI: 60 and 32; expected 70 and 40
#ERR: [Warning] Neither --relay-log nor --relay-log-index were used; so replication may break when this MariaDB server acts as a slave and has its hostname changed. Please use '--log-basename=#' or '--relay-log=<hostname>-relay-bin' to avoid this problem.

PREPARE pppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppppp FROM 'SELECT 1';
SELECT LENGTH(STATEMENT_NAME) FROM performance_schema.prepared_statements_instances;
#CLI: 64; expected 70
#ERR: - (no error)

UPDATE performance_schema.setup_instruments SET ENABLED = 'YES' WHERE NAME = 'wait/lock/metadata/sql/mdl';
SELECT GET_LOCK(REPEAT('k', 100), 0);
SELECT LENGTH(OBJECT_NAME) FROM performance_schema.metadata_locks WHERE OBJECT_TYPE = 'USER LEVEL LOCK';
#CLI: 64; expected 100
#ERR: - (no error)

SET NAMES utf8mb4;
CREATE FUNCTION 中中中中中中中中中中中中中中中中中中中中中中a() RETURNS INT DETERMINISTIC RETURN 1;
SELECT 中中中中中中中中中中中中中中中中中中中中中中a();
SELECT COUNT(*) FROM performance_schema.events_statements_summary_by_program WHERE OBJECT_NAME = '中中中中中中中中中中中中中中中中中中中中中中a';
#CLI: 0; expected 1
#ERR: - (no error)
