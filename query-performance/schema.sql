-- A separate synthetic performance fixture. Run once in a fresh demo database.
-- Primary/unique indexes are part of both compared states.
BEGIN;

CREATE SCHEMA portfolio_bench;

CREATE TABLE portfolio_bench.assessment_types (
    type_id smallint PRIMARY KEY,
    name text COLLATE "C" NOT NULL UNIQUE,
    CONSTRAINT assessment_types_name_nonempty CHECK (btrim(name) <> '')
);

CREATE TABLE portfolio_bench.people (
    person_id bigint PRIMARY KEY,
    first_name text NOT NULL,
    last_name text NOT NULL,
    patronymic text COLLATE "C" NOT NULL,
    CONSTRAINT people_positive_id CHECK (person_id > 0)
);

CREATE TABLE portfolio_bench.enrollments (
    enrollment_id bigint PRIMARY KEY,
    person_id bigint NOT NULL REFERENCES portfolio_bench.people (person_id),
    enrolled_on date NOT NULL,
    study_group text NOT NULL
);

CREATE TABLE portfolio_bench.assessments (
    assessment_id bigint PRIMARY KEY,
    type_id smallint NOT NULL REFERENCES portfolio_bench.assessment_types (type_id),
    person_id bigint NOT NULL REFERENCES portfolio_bench.people (person_id),
    assessed_on date NOT NULL,
    grade_code text NOT NULL,
    CONSTRAINT assessments_grade_code CHECK (grade_code ~ '^[0-5]$')
);

COMMENT ON SCHEMA portfolio_bench IS
    'Deterministic synthetic fixture for two before/after index experiments; not production data.';

COMMIT;
