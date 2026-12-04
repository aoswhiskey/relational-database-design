-- New, fully synthetic fixtures. Deterministic identity values assume the
-- freshly created schema from schema.sql. Rerunning the seed is not supported.
INSERT INTO world.psychological_condition (name)
VALUES ('happy'), ('sad'), ('anger');

INSERT INTO world.people (name, condition_id, gender, is_isolated)
VALUES ('Olwin', 1, 'male', false),
       ('Hilvar', 2, 'male', true),
       ('Olwin', 3, 'unspecified', false),
       ('Nara', 1, 'female', false);

INSERT INTO world.item (name) VALUES ('screen'), ('gate');

INSERT INTO world.item_interaction (people_id, item_id, interaction_type)
VALUES (1, 1, 'look'), (1, 1, 'touch'), (2, 1, 'look'), (1, 2, 'open');

INSERT INTO world.goal (name)
VALUES ('end_of_isolation'), ('explore'), ('unrecorded_goal');

INSERT INTO world.goal_achievement (people_id, goal_id, achieved_at)
VALUES (1, 1, '2024-01-01T10:00:00Z'),
       (2, 2, '2024-01-03T11:00:00Z'),
       (3, 1, '2024-01-04T12:00:00Z');

INSERT INTO world.place (name, x_km, y_km, z_km)
VALUES ('Liz', 0, 0, 0),
       ('Diaspar', 3, 4, 0),
       ('Somewhere', 0, 0, 12),
       ('Somewhere', 3, 4, 12),
       ('Shared coordinates', 0, 0, 0);

INSERT INTO world.place_visited (people_id, place_id, first_visited_at)
VALUES (1, 1, '2024-01-01T09:00:00Z'),
       (1, 2, '2024-01-02T09:00:00Z'),
       (2, 1, '2024-01-03T09:00:00Z'),
       (3, 3, '2024-01-04T09:00:00Z');
