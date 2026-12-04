-- Fresh database only. This script deliberately does not drop existing objects.
CREATE SCHEMA world;

CREATE TABLE world.psychological_condition (
    condition_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE CHECK (name = btrim(name) AND name <> '')
);

CREATE TABLE world.people (
    people_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL CHECK (name = btrim(name) AND name <> ''),
    condition_id bigint NOT NULL REFERENCES world.psychological_condition (condition_id),
    gender text NOT NULL CHECK (gender = btrim(gender) AND gender <> ''),
    is_isolated boolean NOT NULL DEFAULT false
);

CREATE TABLE world.item (
    item_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL CHECK (name = btrim(name) AND name <> '')
);

-- A set of observed interaction facts, not an event log: repeats of the same
-- person/item/type are not stored; different interaction types are distinct.
CREATE TABLE world.item_interaction (
    people_id bigint NOT NULL REFERENCES world.people (people_id),
    item_id bigint NOT NULL REFERENCES world.item (item_id),
    interaction_type text NOT NULL CHECK (interaction_type = btrim(interaction_type) AND interaction_type <> ''),
    PRIMARY KEY (people_id, item_id, interaction_type)
);

CREATE TABLE world.goal (
    goal_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL CHECK (name = btrim(name) AND name <> '')
);

-- A goal is achieved by a particular person. Absence of a row means that no
-- achievement is recorded, not that every person has been assigned this goal.
CREATE TABLE world.goal_achievement (
    people_id bigint NOT NULL REFERENCES world.people (people_id),
    goal_id bigint NOT NULL REFERENCES world.goal (goal_id),
    achieved_at timestamptz NOT NULL,
    PRIMARY KEY (people_id, goal_id)
);

-- Cartesian coordinates in kilometres, not latitude/longitude. Equal names
-- and equal coordinates are permitted for distinct places.
CREATE TABLE world.place (
    place_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL CHECK (name = btrim(name) AND name <> ''),
    x_km numeric(14, 6) NOT NULL CHECK (x_km <> 'NaN'::numeric),
    y_km numeric(14, 6) NOT NULL CHECK (y_km <> 'NaN'::numeric),
    z_km numeric(14, 6) NOT NULL CHECK (z_km <> 'NaN'::numeric)
);

CREATE TABLE world.place_visited (
    people_id bigint NOT NULL REFERENCES world.people (people_id),
    place_id bigint NOT NULL REFERENCES world.place (place_id),
    first_visited_at timestamptz NOT NULL,
    PRIMARY KEY (people_id, place_id)
);

COMMENT ON SCHEMA world IS 'Synthetic reconstruction of the schema-design exercise, separate from the academic query database';
COMMENT ON TABLE world.place IS 'Cartesian kilometres; numeric precision bounds values and excludes infinity, CHECK excludes NaN';
COMMENT ON TABLE world.item_interaction IS 'Set of recorded interaction facts, not repeated timestamped events';
COMMENT ON TABLE world.goal_achievement IS 'One recorded achievement per person and goal; no global goal completion flag';
