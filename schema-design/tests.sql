-- Transactional tests use explicit high IDs so identity sequences are not
-- advanced by tests (sequence nextval itself is not transactional).
BEGIN;

DO $test$
BEGIN
    IF (SELECT count(*) FROM world.psychological_condition) <> 3
       OR (SELECT count(*) FROM world.people) <> 4
       OR (SELECT count(*) FROM world.item) <> 2
       OR (SELECT count(*) FROM world.item_interaction) <> 4
       OR (SELECT count(*) FROM world.goal) <> 3
       OR (SELECT count(*) FROM world.goal_achievement) <> 3
       OR (SELECT count(*) FROM world.place) <> 5
       OR (SELECT count(*) FROM world.place_visited) <> 4 THEN
        RAISE EXCEPTION 'Unexpected seed cardinalities';
    END IF;
    IF (SELECT count(*) FROM world.people WHERE name = 'Olwin') <> 2 THEN
        RAISE EXCEPTION 'Duplicate display names must represent distinct people';
    END IF;
    IF EXISTS (SELECT 1 FROM world.goal_achievement WHERE goal_id = 3) THEN
        RAISE EXCEPTION 'Goal 3 must have zero recorded achievements';
    END IF;
END;
$test$;

DO $test$
BEGIN
    IF abs(world.calculate_place_distance(1, 2) - 5.0) > 1e-12
       OR abs(world.calculate_place_distance(1, 3, 'K') - 12.0) > 1e-12
       OR abs(world.calculate_place_distance(1, 4, 'K') - 13.0) > 1e-12
       OR abs(world.calculate_place_distance(1, 2, 'M') - 3.1068559611866697) > 1e-12 THEN
        RAISE EXCEPTION 'Known Euclidean distances or mile conversion differ';
    END IF;
    IF world.calculate_place_distance(1, 1) <> 0
       OR world.calculate_place_distance(1, 5) <> 0
       OR world.calculate_place_distance(1, 4) <> world.calculate_place_distance(4, 1) THEN
        RAISE EXCEPTION 'Zero-distance or symmetry property violated';
    END IF;
END;
$test$;

DO $test$
BEGIN
    BEGIN
        PERFORM world.calculate_place_distance(999999, 1);
        RAISE EXCEPTION 'Expected no_data_found for the first place';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    BEGIN
        PERFORM world.calculate_place_distance(1, 999999);
        RAISE EXCEPTION 'Expected no_data_found for the second place';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    BEGIN
        PERFORM world.calculate_place_distance(NULL, 1);
        RAISE EXCEPTION 'Expected null_value_not_allowed';
    EXCEPTION WHEN null_value_not_allowed THEN NULL;
    END;
    BEGIN
        PERFORM world.calculate_place_distance(1, NULL);
        RAISE EXCEPTION 'Expected null_value_not_allowed';
    EXCEPTION WHEN null_value_not_allowed THEN NULL;
    END;
    BEGIN
        PERFORM world.calculate_place_distance(1, 2, NULL);
        RAISE EXCEPTION 'Expected null_value_not_allowed';
    EXCEPTION WHEN null_value_not_allowed THEN NULL;
    END;
    BEGIN
        PERFORM world.calculate_place_distance(1, 2, 'm');
        RAISE EXCEPTION 'Expected invalid_parameter_value for unsupported units';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
END;
$test$;

DO $test$
BEGIN
    BEGIN
        INSERT INTO world.psychological_condition (condition_id, name) OVERRIDING SYSTEM VALUE
        VALUES (99001, 'happy');
        RAISE EXCEPTION 'Expected unique_violation for condition name';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO world.people (people_id, name, condition_id, gender) OVERRIDING SYSTEM VALUE
        VALUES (99001, 'Test', 999999, 'unspecified');
        RAISE EXCEPTION 'Expected foreign_key_violation for condition';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO world.goal_achievement (people_id, goal_id, achieved_at)
        VALUES (1, 1, '2025-01-01T00:00:00Z');
        RAISE EXCEPTION 'Expected unique_violation for repeated personal achievement';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO world.item_interaction VALUES (1, 1, 'look');
        RAISE EXCEPTION 'Expected unique_violation for the same interaction fact';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO world.place_visited VALUES (1, 1, '2025-01-01T00:00:00Z');
        RAISE EXCEPTION 'Expected unique_violation for a repeated first-visit record';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        DELETE FROM world.people WHERE people_id = 1;
        RAISE EXCEPTION 'Expected foreign_key_violation instead of silent dependent deletion';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
END;
$test$;

DO $test$
BEGIN
    BEGIN
        INSERT INTO world.place (place_id, name, x_km, y_km, z_km) OVERRIDING SYSTEM VALUE
        VALUES (99001, 'NaN test', 'NaN', 0, 0);
        RAISE EXCEPTION 'Expected check_violation for non-finite numeric coordinates';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO world.place (place_id, name, x_km, y_km, z_km) OVERRIDING SYSTEM VALUE
        VALUES (99001, 'Infinity test', 'Infinity', 0, 0);
        RAISE EXCEPTION 'Expected numeric_value_out_of_range for infinity';
    EXCEPTION WHEN numeric_value_out_of_range THEN NULL;
    END;
    BEGIN
        INSERT INTO world.place (place_id, name, x_km, y_km, z_km) OVERRIDING SYSTEM VALUE
        VALUES (99001, 'Missing test', NULL, 0, 0);
        RAISE EXCEPTION 'Expected not_null_violation for missing coordinates';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO world.goal (goal_id, name) OVERRIDING SYSTEM VALUE VALUES (99001, ' ');
        RAISE EXCEPTION 'Expected check_violation for empty trimmed names';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
END;
$test$;

-- Demonstrate that distances are calculated from current coordinates, so
-- changing a place cannot leave a contradictory stored distance behind.
DO $test$
BEGIN
    UPDATE world.place SET x_km = 6, y_km = 8 WHERE place_id = 2;
    IF abs(world.calculate_place_distance(1, 2) - 10.0) > 1e-12 THEN
        RAISE EXCEPTION 'Distance did not reflect the updated coordinates';
    END IF;
    INSERT INTO world.people (people_id, name, condition_id, gender) OVERRIDING SYSTEM VALUE
    VALUES (99001, 'Olwin', 1, 'unspecified');
    IF (SELECT count(*) FROM world.people WHERE name = 'Olwin') <> 3 THEN
        RAISE EXCEPTION 'A display name must not act as a candidate key';
    END IF;
END;
$test$;

ROLLBACK;

DO $test$
BEGIN
    IF abs(world.calculate_place_distance(1, 2) - 5.0) > 1e-12
       OR (SELECT count(*) FROM world.people) <> 4 THEN
        RAISE EXCEPTION 'Transactional tests changed the seed';
    END IF;
END;
$test$;

SELECT 'schema-design: all assertions passed' AS validation;
