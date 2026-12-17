SET @p= ST_GeomFromText('POLYGON((0 0,10 0,10 10,0 10,0 0))');
SET @q= ST_GeomFromText('POINT(0 5)');
SELECT MBRWithin(@q, @p), MBRContains(@p, @q);
#CLI: 0, 1; expected the same value in both columns
#ERR: - (no error)
