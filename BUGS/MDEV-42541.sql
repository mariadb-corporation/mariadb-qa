# Requires a debug build started with --max_allowed_packet=1073741824
CREATE TABLE t1 (a LONGBLOB) ENGINE=Aria;
INSERT INTO t1 VALUES (REPEAT('a',268435456));
#CLI: - (no error)
#ERR: safe_mutex: Found wrong usage of mutex 'share->bitmap.bitmap_lock' and 'share->intern_lock'
