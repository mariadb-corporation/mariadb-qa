# Connector/J required: start the server with TZ=Asia/Shanghai; connect with connectionTimeZone=SERVER&preserveInstants=true; insert row a=2 with setTimestamp(new Timestamp(1700000000000L)); read ts with getTimestamp()
CREATE OR REPLACE TABLE t1 (a INT, ts TIMESTAMP);
INSERT INTO t1 VALUES (1, FROM_UNIXTIME(1700000000));
SELECT a, UNIX_TIMESTAMP(ts), ts FROM t1 ORDER BY a;
#CLI: getTimestamp() of a=1 gives 1700050400, 50400 seconds off; a=2 is stored as 1699949600; expected 1700000000 for both
#ERR: - (no error)
