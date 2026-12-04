# Практика SQL-запросов

Здесь я собрал восемь задач на базе со студентами, группами, дисциплинами и оценками. Использовал JOIN, подзапросы, EXISTS, CTE и оконные функции. Все имена и записи в базе вымышлены.

| Задача | Запрос |
|---|---|
| Соединить типы и события оценивания | [INNER JOIN](queries/01_inner_join.sql) |
| Сохранить строки без совпадений и сравнить фильтры в ON и WHERE | [LEFT JOIN](queries/02_left_join.sql) |
| Найти студентов младше 20 лет | [Условия по возрасту](queries/03_under_20.sql) |
| Найти совпадения отчеств у преподавателей и студентов | [Группировка](queries/04_patronymics_exactly_ten.sql) |
| Сравнить средний балл студента с оценками другой группы | [Средние и подзапросы](queries/05_group_average.sql) |
| Отобрать зачисления по дате, программе и форме обучения | [EXISTS](queries/06_admissions.sql) |
| Найти отличников | [EXISTS и NOT EXISTS](queries/07_excellent_students.sql) |
| Посчитать активность по неделям, изменения и накопительный итог | [Оконные функции](queries/08_weekly_activity.sql) |

[Готовые ответы в CSV](../results/queries/) · [SQL-проверки](tests.sql)

В тестах проверяю повторы, NULL, отсутствие оценок и неделю без событий. Общий запуск — `python scripts/run_demo.py` из корня проекта.

## Схема базы

<!-- ER_DIAGRAM_START -->
```mermaid
erDiagram
    admission_orders {
        int8 order_id PK
        text order_number
        text order_state
    }
    assessment_types {
        int2 type_id PK
        text name
    }
    assessments {
        int8 assessment_id PK
        int8 student_id FK
        int2 type_id FK
        date occurred_on
        text raw_grade
    }
    departments {
        int2 department_id PK
        text code
        text name
    }
    enrollments {
        int8 enrollment_id PK
        int8 student_id FK
        text group_code FK
        date enrolled_on
        int8 order_id FK
    }
    people {
        int8 person_id PK
        text surname
        text given_name
        text patronymic
        date birth_date
    }
    programs {
        int2 program_id PK
        text code
        text name
    }
    students {
        int8 person_id PK,FK
        text record_book_number
    }
    study_groups {
        text group_code PK
        int8 plan_id FK
    }
    study_modes {
        int2 mode_id PK
        text code
        text name
    }
    study_plans {
        int8 plan_id PK
        int2 department_id FK
        int2 program_id FK
        int2 mode_id FK
        int2 course
    }
    teachers {
        int8 person_id PK,FK
    }
    admission_orders ||--o{ enrollments : "order_id"
    assessment_types ||--o{ assessments : "type_id"
    departments ||--o{ study_plans : "department_id"
    people ||--o| students : "person_id"
    people ||--o| teachers : "person_id"
    programs ||--o{ study_plans : "program_id"
    students ||--o{ assessments : "student_id"
    students ||--o{ enrollments : "student_id"
    study_groups ||--o{ enrollments : "group_code"
    study_modes ||--o{ study_plans : "mode_id"
    study_plans ||--o{ study_groups : "plan_id"
```
<!-- ER_DIAGRAM_END -->

[Исходник диаграммы](er-diagram.mmd)
