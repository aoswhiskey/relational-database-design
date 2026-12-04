-- Apply only after baseline measurement; do not remove existing PK/UNIQUE indexes.
-- These are candidates being measured, not unconditional production recommendations.
BEGIN;

CREATE INDEX assessments_type_id_assessment_id_cover_idx
    ON portfolio_bench.assessments (type_id, assessment_id)
    INCLUDE (assessed_on);

CREATE INDEX people_patronymic_person_id_cover_idx
    ON portfolio_bench.people (patronymic, person_id)
    INCLUDE (last_name);

CREATE INDEX enrollments_person_id_cover_idx
    ON portfolio_bench.enrollments (person_id)
    INCLUDE (enrolled_on, enrollment_id);

COMMIT;
