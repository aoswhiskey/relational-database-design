-- Fixed reference date makes the example and its boundary tests reproducible.
CREATE OR REPLACE VIEW academic.q03_under_20 AS
SELECT EXISTS (
    SELECT 1
    FROM academic.students AS s
    JOIN academic.people AS p ON p.person_id = s.person_id
    WHERE p.birth_date <= DATE '2026-01-01'
      AND p.birth_date > (DATE '2026-01-01' - INTERVAL '20 years')::date
      AND EXISTS (
          SELECT 1
          FROM academic.enrollments AS e
          JOIN academic.study_groups AS g ON g.group_code = e.group_code
          JOIN academic.study_plans AS sp ON sp.plan_id = g.plan_id
          JOIN academic.departments AS d ON d.department_id = sp.department_id
          WHERE e.student_id = s.person_id AND d.code = 'KTIU'
      )
) AS has_under_20;

SELECT * FROM academic.q03_under_20;
