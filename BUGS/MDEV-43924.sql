# Requires m/s setup with binlog_format=ROW; on the slave, after the CREATE TABLE: SET GLOBAL slave_run_triggers_for_rbr= YES; CREATE TRIGGER tr1 BEFORE INSERT ON t1 FOR EACH ROW SET NEW.b = UPPER(NEW.b); run the second INSERT and the CHECK TABLE on the slave
CREATE TABLE t1 (id INT PRIMARY KEY, b TEXT COLLATE utf8mb4_bin, UNIQUE KEY (b)) ENGINE=InnoDB;
INSERT INTO t1 VALUES (1, 'a');
INSERT INTO t1 VALUES (2, 'A');
CHECK TABLE t1 EXTENDED;
#CLI: the second INSERT succeeds, the slave has 2 rows with b = 'A', and CHECK TABLE gives "Index 'b' contains 1 entries, should be 2." and Corrupt; expected ERROR 1062 on the second INSERT
#ERR: - (no error)
