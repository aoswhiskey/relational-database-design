-- No FROM distance: a scalar function call produces one row independently
-- of the number of records in any unrelated relation.
SELECT world.calculate_place_distance(1, 2) AS distance_km,
       world.calculate_place_distance(1, 2, 'M') AS distance_miles;

SELECT p1.place_id AS from_id, p1.name AS from_name,
       p2.place_id AS to_id, p2.name AS to_name,
       world.calculate_place_distance(p1.place_id, p2.place_id) AS distance_km
FROM world.place AS p1
JOIN world.place AS p2 ON p1.place_id < p2.place_id
ORDER BY p1.place_id, p2.place_id;

-- Counts include goals with no recorded achievement; count a right-side key,
-- not COUNT(*), to avoid treating the NULL-extended row as an achievement.
SELECT g.goal_id, g.name, count(a.people_id) AS recorded_achievers
FROM world.goal AS g
LEFT JOIN world.goal_achievement AS a ON a.goal_id = g.goal_id
GROUP BY g.goal_id, g.name
ORDER BY g.goal_id;

-- People with no visits remain visible. Distinct fictional people can have
-- the same display name, so grouping includes the stable identity key.
SELECT p.people_id, p.name, count(v.place_id) AS visited_places
FROM world.people AS p
LEFT JOIN world.place_visited AS v ON v.people_id = p.people_id
GROUP BY p.people_id, p.name
ORDER BY p.people_id;
