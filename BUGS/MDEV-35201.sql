SELECT ST_CROSSES( ST_GEOMFROMTEXT('LINESTRING( 0 0, 1 1)'), ST_GEOMFROMTEXT(' LINESTRING( 0 0, 1 3 )') )a;
#CLI: 1; expected 0
#ERR: - (no error)

SELECT ST_Crosses(ST_GeomFromText('LINESTRING(2 1,6 4)'), ST_GeomFromText('LINESTRING(4 2,0 0)'));
SELECT ST_Crosses(ST_GeomFromText('LINESTRING(0 3,6 3)'), ST_GeomFromText('POLYGON((0 3,4 5,0 5,0 3))'));
SELECT ST_Crosses(ST_GeomFromText('MULTIPOINT(6 4,4 2)'), ST_GeomFromText('LINESTRING(4 2,0 0)'));
SELECT ST_Crosses(ST_GeomFromText('MULTIPOINT(5 2,2 5)'), ST_GeomFromText('POLYGON((0 3,4 5,0 5,0 3))'));
#CLI: 1, 1, 1 and 1; expected 0, 0, 0 and 0
#ERR: - (no error)
