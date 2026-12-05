# Needs the partition plugin.
CREATE TABLE t1 (a INT) ENGINE=MyISAM WITH SYSTEM VERSIONING PARTITION BY SYSTEM_TIME LIMIT 3;
ALTER TABLE t1 ENGINE=Aria PARTITION BY SYSTEM_TIME LIMIT 3;
#CLI: ERROR 1497 (HY000): The mix of handlers in the partitions is not allowed in this version of MariaDB; expected Query OK, and t1 an Aria table
#ERR: - (no error)
