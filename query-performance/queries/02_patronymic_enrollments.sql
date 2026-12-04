-- Отбор по отчеству и ID человека в зачислении.
-- Фильтр WHERE убирает строки без зачисления; здесь INNER JOIN дал бы тот же ответ.
-- Ожидаю 267 строк. Все имена вымышлены.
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
