-- A small synthetic teaching model, not a reconstruction of ITMO's production DB.
-- Run once in a fresh demo database. This file never drops existing objects.
CREATE SCHEMA academic;

CREATE TABLE academic.people (
    person_id bigint PRIMARY KEY,
    surname text NOT NULL CHECK (btrim(surname) <> ''),
    given_name text NOT NULL CHECK (btrim(given_name) <> ''),
    patronymic text,
    birth_date date
);

-- Roles are explicit and may overlap. "Not a student" does not mean "teacher".
CREATE TABLE academic.students (
    person_id bigint PRIMARY KEY REFERENCES academic.people(person_id),
    record_book_number text NOT NULL UNIQUE
);
CREATE TABLE academic.teachers (
    person_id bigint PRIMARY KEY REFERENCES academic.people(person_id)
);

CREATE TABLE academic.departments (
    department_id smallint PRIMARY KEY,
    code text NOT NULL UNIQUE,
    name text NOT NULL
);
CREATE TABLE academic.study_modes (
    mode_id smallint PRIMARY KEY,
    code text NOT NULL UNIQUE,
    name text NOT NULL
);
CREATE TABLE academic.programs (
    program_id smallint PRIMARY KEY,
    code text NOT NULL UNIQUE,
    name text NOT NULL
);
CREATE TABLE academic.study_plans (
    plan_id bigint PRIMARY KEY,
    department_id smallint NOT NULL REFERENCES academic.departments(department_id),
    program_id smallint NOT NULL REFERENCES academic.programs(program_id),
    mode_id smallint NOT NULL REFERENCES academic.study_modes(mode_id),
    course smallint NOT NULL CHECK (course BETWEEN 1 AND 6),
    UNIQUE (department_id, program_id, mode_id, course)
);
CREATE TABLE academic.study_groups (
    group_code text PRIMARY KEY,
    plan_id bigint NOT NULL REFERENCES academic.study_plans(plan_id)
);
CREATE TABLE academic.admission_orders (
    order_id bigint PRIMARY KEY,
    order_number text NOT NULL UNIQUE,
    order_state text NOT NULL CHECK (order_state IN ('confirmed', 'cancelled'))
);
CREATE TABLE academic.enrollments (
    enrollment_id bigint PRIMARY KEY,
    student_id bigint NOT NULL REFERENCES academic.students(person_id),
    group_code text NOT NULL REFERENCES academic.study_groups(group_code),
    enrolled_on date NOT NULL,
    order_id bigint NOT NULL REFERENCES academic.admission_orders(order_id),
    UNIQUE (student_id, group_code, enrolled_on)
);

CREATE TABLE academic.assessment_types (
    type_id smallint PRIMARY KEY,
    name text NOT NULL UNIQUE
);
-- Grain: one assessment event. Repeated attempts are distinct events, not duplicate
-- deliveries. raw_grade deliberately permits source-quality edge cases for SQL.
CREATE TABLE academic.assessments (
    assessment_id bigint PRIMARY KEY,
    student_id bigint NOT NULL REFERENCES academic.students(person_id),
    type_id smallint NOT NULL REFERENCES academic.assessment_types(type_id),
    occurred_on date NOT NULL,
    raw_grade text
);

CREATE VIEW academic.numeric_assessments AS
SELECT a.*,
       -- CASE guards the cast itself; WHERE conditions have no guaranteed order.
       CASE WHEN raw_grade COLLATE "C" ~ '^[0-5]$'
            THEN raw_grade::smallint END AS numeric_grade,
       CASE WHEN raw_grade IS NULL THEN 'missing'
            WHEN raw_grade COLLATE "C" ~ '^[0-5]$' THEN 'numeric'
            WHEN raw_grade IN ('зачет', 'осв') THEN 'neutral'
            WHEN raw_grade IN ('незач', 'неявка') THEN 'unsuccessful'
            ELSE 'invalid' END AS grade_kind
FROM academic.assessments AS a;
