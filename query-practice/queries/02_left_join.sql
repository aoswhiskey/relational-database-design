-- Фильтр в ON сохраняет людей без подходящей строки справа. NULL означает отсутствие совпадения.
-- Фильтр правой таблицы в WHERE убирает строки без совпадений.
-- Выбор варианта зависит от нужного набора людей.
CREATE OR REPLACE VIEW academic.q02_left_join AS
SELECT p.person_id, s.record_book_number AS matching_record_book_number,
       e.group_code AS matching_group_code
FROM academic.people AS p
LEFT JOIN academic.students AS s
       ON s.person_id = p.person_id AND s.person_id = 105590
LEFT JOIN academic.enrollments AS e
       ON e.student_id = s.person_id AND e.enrollment_id > 100410
WHERE p.given_name COLLATE "C" < 'Николай' COLLATE "C";

CREATE OR REPLACE VIEW academic.q02_where_filter AS
SELECT p.person_id, s.record_book_number AS matching_record_book_number,
       e.group_code AS matching_group_code
FROM academic.people AS p
LEFT JOIN academic.students AS s ON s.person_id = p.person_id
LEFT JOIN academic.enrollments AS e ON e.student_id = s.person_id
WHERE p.given_name COLLATE "C" < 'Николай' COLLATE "C"
  AND s.person_id = 105590
  AND e.enrollment_id > 100410;

SELECT * FROM academic.q02_left_join ORDER BY person_id;
SELECT * FROM academic.q02_where_filter ORDER BY person_id;
