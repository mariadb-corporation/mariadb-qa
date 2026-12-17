SET @p1= ST_GeomFromText('POLYGON((0 0,12 0,12 12,0 12,0 0),(1 1,1 5,5 5,5 1,1 1),(7 1,7 5,11 5,11 1,7 1))');
SET @p2= ST_GeomFromText('POLYGON((0 0,12 0,12 12,0 12,0 0),(7 1,7 5,11 5,11 1,7 1),(1 1,1 5,5 5,5 1,1 1))');
SELECT ST_AsText(ST_Centroid(@p1)), ST_AsText(ST_Centroid(@p2)), ST_Area(@p1);
#CLI: POINT(6.046875 6.796875), POINT(5.953125 6.796875) and 112; expected POINT(6 6.857142857142857) for both
#ERR: - (no error)
