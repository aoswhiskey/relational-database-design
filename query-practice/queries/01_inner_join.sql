-- Original task 1: retain assessment-event multiplicity, deterministic lexical order.
CREATE OR REPLACE VIEW academic.q01_inner_join AS
SELECT t.type_id, a.student_id
FROM academic.assessment_types AS t
JOIN academic.assessments AS a ON a.type_id = t.type_id
WHERE t.name COLLATE "C" > 'Ведомость' COLLATE "C"
  AND a.student_id > 153285;

SELECT * FROM academic.q01_inner_join ORDER BY type_id, student_id;
