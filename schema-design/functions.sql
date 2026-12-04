CREATE OR REPLACE FUNCTION world.calculate_place_distance(
    place1_id bigint,
    place2_id bigint,
    units text DEFAULT 'K'
)
RETURNS double precision
LANGUAGE plpgsql
STABLE
PARALLEL SAFE
SET search_path = pg_catalog, world
AS $function$
DECLARE
    point1 world.place%ROWTYPE;
    point2 world.place%ROWTYPE;
    distance_km double precision;
BEGIN
    IF place1_id IS NULL OR place2_id IS NULL OR units IS NULL THEN
        RAISE EXCEPTION 'Place identifiers and units must not be NULL'
            USING ERRCODE = '22004';
    END IF;
    IF units NOT IN ('K', 'M') THEN
        RAISE EXCEPTION 'Unsupported unit: %. Use K (kilometres) or M (international miles)', units
            USING ERRCODE = '22023';
    END IF;

    SELECT p.* INTO point1 FROM world.place AS p WHERE p.place_id = place1_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Place % does not exist', place1_id USING ERRCODE = 'P0002';
    END IF;
    SELECT p.* INTO point2 FROM world.place AS p WHERE p.place_id = place2_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Place % does not exist', place2_id USING ERRCODE = 'P0002';
    END IF;

    distance_km := sqrt(
        power((point2.x_km - point1.x_km)::double precision, 2)
        + power((point2.y_km - point1.y_km)::double precision, 2)
        + power((point2.z_km - point1.z_km)::double precision, 2)
    );

    -- One international mile is exactly 1.609344 kilometres.
    RETURN CASE units WHEN 'M' THEN distance_km / 1.609344 ELSE distance_km END;
END;
$function$;

COMMENT ON FUNCTION world.calculate_place_distance(bigint, bigint, text)
IS 'Euclidean distance for finite Cartesian km coordinates. K default; M international miles; 22004 NULL, 22023 unit, P0002 unknown place';
