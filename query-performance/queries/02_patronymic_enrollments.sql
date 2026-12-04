-- Motif of original lab 4 query 2: patronymic + enrollment person-ID filter.
-- WHERE on the right-side key intentionally rejects unmatched LEFT JOIN rows.
-- The logical task here requires a qualifying enrollment, so INNER JOIN would
-- be equivalent. This is not a demonstration of preserving unmatched people.
-- Expected: 267 rows. The synthetic patronymic is not a real personal name.
SELECT p.person_id,
       p.last_name,
       e.enrollment_id,
       e.enrolled_on
FROM portfolio_bench.people AS p
LEFT JOIN portfolio_bench.enrollments AS e
  ON e.person_id = p.person_id
WHERE p.patronymic = 'Отчество_007' COLLATE "C"
  AND e.person_id > 163276
ORDER BY p.person_id, e.enrollment_id;
