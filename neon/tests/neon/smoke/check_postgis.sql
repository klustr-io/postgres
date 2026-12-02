\set ON_ERROR_STOP on
DO $$BEGIN
  IF NOT EXISTS (SELECT FROM pg_available_extensions WHERE name = 'postgis') THEN
    RAISE EXCEPTION 'The target database does not advertise PostGIS as available.';
  END IF;
END$$;
CREATE EXTENSION postgis;
CREATE EXTENSION postgis_topology;
CREATE TABLE postgis_runtime_probe (id integer PRIMARY KEY, location geometry(Point,4326));
INSERT INTO postgis_runtime_probe
  SELECT n, ST_SetSRID(ST_MakePoint(n / 1000.0, n / 1000.0),4326)
  FROM generate_series(1,1000) n;
CREATE INDEX postgis_runtime_probe_gist ON postgis_runtime_probe USING gist(location);
ANALYZE postgis_runtime_probe;
SET enable_seqscan = off;
DO $$DECLARE plan json; BEGIN
  IF postgis_lib_version() <> '3.6.4' THEN
    RAISE EXCEPTION 'Unexpected PostGIS library version: %', postgis_lib_version();
  END IF;
  IF NOT ST_Equals(ST_GeomFromGeoJSON('{"type":"Point","coordinates":[1,1]}'),
                   ST_SetSRID(ST_Point(1,1),4326)) THEN
    RAISE EXCEPTION 'PostGIS GeoJSON parsing failed';
  END IF;
  IF NOT ST_Equals(ST_GeomFromGML('<gml:Point xmlns:gml="http://www.opengis.net/gml"><gml:coordinates>1,1</gml:coordinates></gml:Point>',4326),
                   ST_SetSRID(ST_Point(1,1),4326)) THEN
    RAISE EXCEPTION 'PostGIS GML/XML parsing failed';
  END IF;
  IF abs(ST_X(ST_Transform(ST_SetSRID(ST_Point(1,1),4326),3857))-111319.490793) > 0.001 THEN
    RAISE EXCEPTION 'PostGIS coordinate transformation or PROJ data unavailable';
  END IF;
  IF ST_Distance(ST_SetSRID(ST_Point(0,0),4326)::geography,
                 ST_SetSRID(ST_Point(1,0),4326)::geography) NOT BETWEEN 111319 AND 111320 THEN
    RAISE EXCEPTION 'PostGIS geography distance failed';
  END IF;
  IF NOT ST_Equals(ST_Intersection(ST_MakeEnvelope(0,0,2,2,4326),ST_MakeEnvelope(1,1,3,3,4326)),
                   ST_MakeEnvelope(1,1,2,2,4326)) THEN
    RAISE EXCEPTION 'PostGIS GEOS intersection failed';
  END IF;
  IF (SELECT count(*) FROM postgis_runtime_probe WHERE ST_Intersects(location,ST_MakeEnvelope(0.0995,0.0995,0.1005,0.1005,4326))) <> 1 THEN
    RAISE EXCEPTION 'PostGIS indexed spatial query failed';
  END IF;
  EXECUTE 'EXPLAIN (FORMAT JSON) SELECT id FROM postgis_runtime_probe WHERE ST_Intersects(location,ST_MakeEnvelope(0.0995,0.0995,0.1005,0.1005,4326))' INTO plan;
  IF plan::text NOT LIKE '%postgis_runtime_probe_gist%' THEN
    RAISE EXCEPTION 'PostGIS spatial query did not use the GiST index: %', plan;
  END IF;
  IF (SELECT octet_length(ST_AsMVT(tile,'probe')) FROM
      (SELECT id, ST_AsMVTGeom(location,ST_MakeEnvelope(0,0,2,2,4326)) AS geom
       FROM postgis_runtime_probe WHERE id=100) tile) <= 0 THEN
    RAISE EXCEPTION 'PostGIS protobuf vector tile generation failed';
  END IF;
END$$;
RESET enable_seqscan;
SELECT postgis_full_version();
