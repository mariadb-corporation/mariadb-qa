# Connector/J required: getString() reads the DATETIME(3) column, in the text and the binary protocol
CREATE OR REPLACE TABLE t1 (id INT PRIMARY KEY, c1 DATETIME(3));
INSERT INTO t1 VALUES (1, '2020-01-01 10:00:00.120'), (2, '2020-01-01 10:00:00.029');
SELECT c1 FROM t1 ORDER BY id;
#CLI: getString() gives 2020-01-01 10:00:00.120000 and 2020-01-01 10:00:00.29000; expected .120 and .029, as stored
#ERR: - (no error)
