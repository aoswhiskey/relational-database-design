-- Interpretation made explicit: teacher patronymics matching exactly ten DISTINCT
-- full-time students. Teachers and enrollment records must not multiply headcount.
CREATE OR REPLACE VIEW academic.q04_patronymics_exactly_ten AS
WITH teacher_patronymics AS (
    SELECT DISTINCT p.patronymic
    FROM academic.teachers AS t
    JOIN academic.people AS p ON p.person_id = t.person_id
    WHERE p.patronymic IS NOT NULL
)
SELECT tp.patronymic, count(DISTINCT s.person_id) AS student_count
FROM teacher_patronymics AS tp
JOIN academic.people AS p ON p.patronymic = tp.patronymic
JOIN academic.students AS s ON s.person_id = p.person_id
JOIN academic.enrollments AS e ON e.student_id = s.person_id
JOIN academic.study_groups AS g ON g.group_code = e.group_code
JOIN academic.study_plans AS sp ON sp.plan_id = g.plan_id
JOIN academic.study_modes AS m ON m.mode_id = sp.mode_id
WHERE m.code = 'full_time'
GROUP BY tp.patronymic
HAVING count(DISTINCT s.person_id) = 10;

SELECT * FROM academic.q04_patronymics_exactly_ten ORDER BY patronymic COLLATE "C";
