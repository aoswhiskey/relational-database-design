-- Demo definition, not an asserted university policy:
-- at least one numeric grade, every numeric grade = 5; recognized neutral statuses
-- are ignored, but unsuccessful/missing/malformed outcomes prevent classification.
CREATE OR REPLACE VIEW academic.q07_excellent_students AS
SELECT s.person_id AS student_id
FROM academic.students AS s
WHERE EXISTS (
    SELECT 1
    FROM academic.enrollments AS e
    JOIN academic.study_groups AS g ON g.group_code = e.group_code
    JOIN academic.study_plans AS sp ON sp.plan_id = g.plan_id
    JOIN academic.departments AS d ON d.department_id = sp.department_id
    WHERE e.student_id = s.person_id AND d.code = 'KTIU'
)
AND EXISTS (
    SELECT 1 FROM academic.numeric_assessments AS a
    WHERE a.student_id = s.person_id AND a.grade_kind = 'numeric'
)
AND NOT EXISTS (
    SELECT 1 FROM academic.numeric_assessments AS a
    WHERE a.student_id = s.person_id
      AND ((a.grade_kind = 'numeric' AND a.numeric_grade <> 5)
           OR a.grade_kind IN ('missing', 'invalid', 'unsuccessful'))
);

CREATE OR REPLACE VIEW academic.q07_excellent_count AS
SELECT count(*) AS excellent_student_count FROM academic.q07_excellent_students;

SELECT * FROM academic.q07_excellent_students ORDER BY student_id;
SELECT * FROM academic.q07_excellent_count;
