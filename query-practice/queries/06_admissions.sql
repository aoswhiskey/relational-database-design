-- Original boundary is strict: after 2012-09-01, not on/after.
-- Grain: an enrollment/order item; different enrollments are not silently merged.
CREATE OR REPLACE VIEW academic.q06_admissions AS
SELECT e.enrollment_id, e.group_code, p.person_id AS student_id,
       p.surname, p.given_name, p.patronymic,
       o.order_number, o.order_state
FROM academic.enrollments AS e
JOIN academic.people AS p ON p.person_id = e.student_id
JOIN academic.admission_orders AS o ON o.order_id = e.order_id
WHERE e.enrolled_on > DATE '2012-09-01'
  AND EXISTS (
      SELECT 1
      FROM academic.study_groups AS g
      JOIN academic.study_plans AS sp ON sp.plan_id = g.plan_id
      JOIN academic.programs AS pr ON pr.program_id = sp.program_id
      JOIN academic.study_modes AS m ON m.mode_id = sp.mode_id
      WHERE g.group_code = e.group_code
        AND sp.course = 1 AND pr.code = 'SE'
        AND m.code IN ('full_time', 'part_time')
  );

SELECT * FROM academic.q06_admissions ORDER BY enrollment_id;
