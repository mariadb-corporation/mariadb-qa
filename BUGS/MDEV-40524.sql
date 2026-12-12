SELECT ST_Distance(ST_GeomFromText('POINT(5 5)'), ST_GeomFromText('LINESTRING(4 6,6 5)')) AS distance1, ST_Distance(ST_GeomFromText('POINT(5 5)'), ST_GeomFromText('LINESTRING(4 6,6 5,6 6)')) AS distance2;
#CLI: 0.4472135954999579 and 1; expected 0.4472135954999579 and 0.4472135954999579
#ERR: - (no error)

SELECT ST_Distance(ST_GeomFromText('POINT(5 5)'), ST_GeomFromText('POLYGON((4 6,6 5,6 6,4 6))')) AS d_polygon;
#CLI: 1; expected 0.4472135954999579
#ERR: - (no error)

SELECT ST_Distance(ST_GeomFromText('POLYGON((5 3,6 6,4 1,5 3))'), ST_GeomFromText('POLYGON((0 5,5 5,5 6,0 6,0 5))'));
SELECT ST_Distance(ST_GeomFromText('LINESTRING(4 4,1 0,2 1)'), ST_GeomFromText('LINESTRING(4 6,0 5,2 2)'));
SELECT ST_Distance(ST_GeomFromText('MULTIPOINT(0 1,1 1)'), ST_GeomFromText('POLYGON((3 0,6 0,6 4,3 4,3 0))'));
#CLI: 0.6324555320336759, 1 and 2.23606797749979; expected 0.5570860145311559, 0.4 and 2
#ERR: - (no error)
