-- Fixed cardinalities and arithmetic distributions. No random(), clock or input files.
BEGIN;

INSERT INTO portfolio_bench.assessment_types (type_id, name) VALUES
    (1, 'Ведомость'),
    (2, 'Экзаменационный лист'),
    (3, 'Пересдача'),
    (4, 'Зачёт'),
    (5, 'Экзаменационный лист (повтор)');

INSERT INTO portfolio_bench.people (person_id, first_name, last_name, patronymic)
SELECT 150000 + g,
       'Имя_' || lpad(g::text, 5, '0'),
       'Фамилия_' || lpad(g::text, 5, '0'),
       'Отчество_' || lpad(((g - 1) % 100)::text, 3, '0')
FROM generate_series(1, 40000) AS series(g);

INSERT INTO portfolio_bench.enrollments
       (enrollment_id, person_id, enrolled_on, study_group)
SELECT 100000 + g,
       150000 + g,
       DATE '2024-09-01' + ((g * 13) % 366),
       'Группа_' || lpad(((g - 1) % 200)::text, 3, '0')
FROM generate_series(1, 40000) AS series(g);

INSERT INTO portfolio_bench.assessments
       (assessment_id, type_id, person_id, assessed_on, grade_code)
SELECT 1400000 + g,
       (((g - 1) % 5) + 1)::smallint,
       150001 + ((g * 7919) % 40000),
       DATE '2025-01-01' + ((g * 17) % 365),
       (g % 6)::text
FROM generate_series(1, 250000) AS series(g);

COMMIT;
