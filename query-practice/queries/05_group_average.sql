-- Aggregate each student's numeric assessment events BEFORE comparing to a
-- reference maximum. Membership EXISTS prevents repeated enrollments from
-- duplicating the assessment events. Malformed strings never reach an unsafe cast.
CREATE OR REPLACE VIEW academic.q05_group_average AS
WITH student_means AS (
    SELECT p.person_id AS student_id,
           concat_ws(' ', p.surname, p.given_name, p.patronymic) AS full_name,
           avg(a.numeric_grade) AS average_grade,
           count(a.numeric_grade) AS numeric_assessment_count,
           count(*) FILTER (WHERE a.numeric_grade IS NULL) AS excluded_assessment_count
    FROM academic.students AS s
    JOIN academic.people AS p ON p.person_id = s.person_id
    JOIN academic.numeric_assessments AS a ON a.student_id = s.person_id
    WHERE EXISTS (
        SELECT 1 FROM academic.enrollments AS e
        WHERE e.student_id = s.person_id AND e.group_code = '4100'
    )
    GROUP BY p.person_id, p.surname, p.given_name, p.patronymic
), reference_maximum AS (
    SELECT max(a.numeric_grade) AS maximum_grade
    FROM academic.numeric_assessments AS a
    WHERE EXISTS (
        SELECT 1 FROM academic.enrollments AS e
        WHERE e.student_id = a.student_id AND e.group_code = '1101'
    )
)
SELECT sm.*
FROM student_means AS sm
CROSS JOIN reference_maximum AS rm
WHERE sm.average_grade >= rm.maximum_grade;

SELECT * FROM academic.q05_group_average ORDER BY student_id;
