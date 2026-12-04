-- Entirely synthetic fixture. Demo tokens are not names of real students.
BEGIN;

INSERT INTO academic.departments VALUES
    (1, 'KTIU', 'Демонстрационный ФКТИУ'), (2, 'OTHER', 'Другой демонстрационный факультет');
INSERT INTO academic.study_modes VALUES
    (1, 'full_time', 'Очная'), (2, 'part_time', 'Заочная'), (3, 'evening', 'Очно-заочная');
INSERT INTO academic.programs VALUES
    (1, 'SE', 'Программная инженерия'), (2, 'MATH', 'Демонстрационная математика');
INSERT INTO academic.study_plans VALUES
    (1, 1, 1, 1, 1), (2, 1, 1, 2, 1), (3, 1, 1, 3, 1),
    (4, 1, 1, 1, 2), (5, 2, 2, 1, 1), (6, 2, 1, 1, 1);
INSERT INTO academic.study_groups VALUES
    ('4100', 1), ('1101', 1), ('4200', 1), ('OUT', 6), ('TARGET', 5),
    ('AD-A', 1), ('AD-B', 2), ('AD-E', 3), ('AD-Y2', 4), ('AD-MATH', 5);
INSERT INTO academic.admission_orders VALUES
    (1, 'DEMO-HISTORY', 'confirmed'), (2, 'DEMO-TARGET', 'confirmed'),
    (3, 'DEMO-A', 'confirmed'), (4, 'DEMO-B', 'confirmed'),
    (5, 'DEMO-BOUNDARY', 'confirmed'), (6, 'DEMO-EVENING', 'confirmed'),
    (7, 'DEMO-YEAR2', 'confirmed'), (8, 'DEMO-MATH', 'confirmed'),
    (9, 'DEMO-BEFORE', 'confirmed');

INSERT INTO academic.people (person_id, surname, given_name, patronymic, birth_date)
SELECT 200000 + i, 'DemoStudent-' || lpad(i::text, 2, '0'),
       'Я-Демо-' || lpad(i::text, 2, '0'),
       CASE WHEN i <= 10 THEN 'DemoTen' WHEN i <= 19 THEN 'DemoNine' ELSE 'DemoEleven' END,
       CASE WHEN i = 1 THEN DATE '2006-01-02'  -- 19 at the fixed reference date
            WHEN i = 2 THEN DATE '2006-01-01'  -- exactly 20, excluded
            WHEN i = 29 THEN DATE '2027-01-01' -- not born at reference date, excluded
            ELSE DATE '1990-01-01' END
FROM generate_series(1, 30) AS g(i);
INSERT INTO academic.students SELECT 200000 + i, 'DEMO-RB-' || i FROM generate_series(1, 30) AS g(i);

INSERT INTO academic.people VALUES
    (105590, 'DemoTarget', 'А-цель', NULL, DATE '1990-01-01'),
    (105591, 'DemoFilteredStudent', 'Б-другая-запись', 'DemoOther', DATE '1990-01-01'),
    (105592, 'DemoNoStudentRole', 'В-без-роли', NULL, NULL);
INSERT INTO academic.students VALUES (105590, 'DEMO-TARGET-RB'), (105591, 'DEMO-OTHER-RB');

INSERT INTO academic.people (person_id, surname, given_name, patronymic, birth_date)
SELECT 201000 + i, 'DemoAdmission-' || i, 'Я-приём-' || i, 'DemoOther', DATE '1990-01-01'
FROM generate_series(1, 7) AS g(i);
INSERT INTO academic.students SELECT 201000 + i, 'DEMO-ADMISSION-RB-' || i FROM generate_series(1, 7) AS g(i);

INSERT INTO academic.people VALUES
    (900001, 'DemoTeacher-1', 'Я-преподаватель-1', 'DemoTen', DATE '1970-01-01'),
    (900002, 'DemoTeacher-2', 'Я-преподаватель-2', 'DemoTen', DATE '1970-01-01'),
    (900003, 'DemoTeacher-3', 'Я-преподаватель-3', 'DemoNine', DATE '1970-01-01'),
    (900004, 'DemoTeacher-4', 'Я-преподаватель-4', 'DemoEleven', DATE '1970-01-01'),
    (900005, 'DemoTeacher-5', 'Я-преподаватель-5', NULL, DATE '1970-01-01'),
    (900010, 'DemoOtherRole', 'Я-не-преподаватель', 'DemoOther', DATE '1970-01-01');
INSERT INTO academic.teachers SELECT generate_series(900001, 900005);

INSERT INTO academic.enrollments
SELECT 110000 + i, 200000 + i,
       CASE WHEN i <= 5 THEN '4100' WHEN i IN (11, 12) THEN '1101'
            WHEN i = 30 THEN 'OUT' ELSE '4200' END,
       DATE '2012-08-31', 1
FROM generate_series(1, 30) AS g(i);
-- A second historical membership must not multiply a student's grades or headcount.
INSERT INTO academic.enrollments VALUES
    (120001, 200001, '4100', DATE '2012-08-30', 1),
    (100410, 105590, 'TARGET', DATE '2012-08-30', 2),
    (100411, 105590, 'TARGET', DATE '2012-08-31', 2),
    (100412, 105591, '4200', DATE '2012-08-31', 1),
    (301001, 201001, 'AD-A', DATE '2012-09-02', 3),
    (301002, 201002, 'AD-B', DATE '2012-09-03', 4),
    (301003, 201003, 'AD-A', DATE '2012-09-01', 5),
    (301004, 201004, 'AD-E', DATE '2012-09-02', 6),
    (301005, 201005, 'AD-Y2', DATE '2012-09-02', 7),
    (301006, 201006, 'AD-MATH', DATE '2012-09-02', 8),
    (301007, 201007, 'AD-A', DATE '2012-08-31', 9);

INSERT INTO academic.assessment_types VALUES
    (1, 'Ведомость'), (2, 'Экзаменационный лист'), (3, 'Аттестация'), (4, 'Зачёт');
INSERT INTO academic.assessments VALUES
    (1, 105590, 2, DATE '2025-01-06', '5'),
    (101, 200001, 1, DATE '2025-01-06', '5'),
    (102, 200001, 1, DATE '2025-01-13', '3'),
    (103, 200002, 1, DATE '2025-01-06', '5'),
    (104, 200002, 1, DATE '2025-01-20', '1'),
    (105, 200003, 1, DATE '2025-01-06', '4'),
    (106, 200003, 1, DATE '2025-01-20', '4'),
    (107, 200003, 3, DATE '2025-01-20', 'зачет'),
    (108, 200003, 3, DATE '2025-01-20', NULL),
    (109, 200005, 1, DATE '2025-01-06', '3'),
    (110, 200005, 1, DATE '2025-01-13', '3'),
    (111, 200006, 1, DATE '2025-01-06', '5'),
    (112, 200006, 1, DATE '2025-01-20', '5'),
    (113, 200006, 3, DATE '2025-01-20', 'зачет'),
    (114, 200007, 1, DATE '2025-01-06', '5'),
    (115, 200007, 1, DATE '2025-01-13', '4'),
    (116, 200009, 1, DATE '2025-01-06', '5'),
    (117, 200009, 1, DATE '2025-01-20', '5x'),
    (118, 200010, 1, DATE '2025-01-06', '5'),
    (119, 200010, 1, DATE '2025-01-20', NULL),
    (120, 200013, 1, DATE '2025-01-06', '5'),
    (121, 200013, 3, DATE '2025-01-20', 'неявка'),
    (122, 200014, 3, DATE '2025-01-06', 'зачет'),
    (123, 200015, 1, DATE '2025-01-06', '5'),
    (124, 200015, 3, DATE '2025-01-20', 'осв'),
    (125, 200016, 1, DATE '2025-01-06', '5'),
    (126, 200016, 3, DATE '2025-01-20', 'незач'),
    (127, 200017, 1, DATE '2025-01-06', '0'),
    (128, 200018, 1, DATE '2025-01-06', '99'),
    (129, 200019, 1, DATE '2025-01-06', '10'),
    (201, 200011, 2, DATE '2025-01-06', '4'),
    (202, 200011, 2, DATE '2025-01-13', '2'),
    (203, 200012, 2, DATE '2025-01-20', '3'),
    (204, 200012, 3, DATE '2025-01-20', '5x'),
    (301, 200020, 4, DATE '2025-01-20', 'зачет');

COMMIT;
