-- Отбор по типу и диапазону ID оценки.
-- COLLATE "C" задаёт одинаковый порядок строк.
-- Ожидаю 31999 строк. ORDER BY нужен для сравнения полных ответов.
SELECT a.assessment_id,
       t.name AS assessment_type,
       a.assessed_on
FROM portfolio_bench.assessments AS a
JOIN portfolio_bench.assessment_types AS t
  ON t.type_id = a.type_id
WHERE t.name > 'Экзаменационный лист' COLLATE "C"
  AND a.assessment_id > 1490007
ORDER BY a.assessment_id;
