-- Motif of original lab 4 query 1: assessment type + assessment-ID range.
-- The original extra assessment_id > 1250972 is redundant with > 1490007.
-- COLLATE "C" makes the deliberately lexical name predicate reproducible.
-- Expected: 31999 rows. ORDER BY gives a stable fingerprint over full results.
SELECT a.assessment_id,
       t.name AS assessment_type,
       a.assessed_on
FROM portfolio_bench.assessments AS a
JOIN portfolio_bench.assessment_types AS t
  ON t.type_id = a.type_id
WHERE t.name > 'Экзаменационный лист' COLLATE "C"
  AND a.assessment_id > 1490007
ORDER BY a.assessment_id;
