CREATE TABLE t1(geom geometry NOT NULL);
CREATE TABLE t2(geom geometry NOT NULL);
INSERT INTO t1 (geom) VALUES(ST_GeomFromText('POLYGON ((0 0, 0 1, 1 1, 1 0, 0 0))'));
INSERT INTO t2 (geom) VALUES(ST_GeomFromText('POLYGON ((1 1, 1 2, 2 2, 2 1, 1 1))'));
SELECT ST_DIMENSION(ST_INTERSECTION(t1.geom, t2.geom)), ST_OVERLAPS(t1.geom, t2.geom) FROM t1, t2;
#CLI: 0 and 1; expected 0 and 0
#ERR: - (no error)

SELECT ST_Overlaps(ST_GeomFromText('LINESTRING(2 3,0 5,0 3,5 2)'), ST_GeomFromText('LINESTRING(3 4,6 1,4 1)'));
SELECT ST_Overlaps(ST_GeomFromText('POLYGON((0 3,2 3,2 5,0 5,0 3))'), ST_GeomFromText('POLYGON((0 5,5 5,5 6,0 6,0 5))'));
#CLI: 1 and 1; expected 0 and 0
#ERR: - (no error)
