# Needs the partition plugin.
SET system_versioning_alter_history= KEEP;
CREATE TABLE t1 (a INT) WITH SYSTEM VERSIONING PARTITION BY SYSTEM_TIME (PARTITION p0 HISTORY, PARTITION pn CURRENT);
ALTER TABLE t1 ADD PARTITION (PARTITION p1 HISTORY);
ALTER TABLE t1 ADD COLUMN b INT;
#CLI: ADD PARTITION gives Warning (Code 4115); ADD COLUMN gives ERROR 4115 (HY000): Maybe missing parameters: no rotation condition for multiple HISTORY partitions.; expected the warning only, as for ADD PARTITION
#ERR: - (no error)
