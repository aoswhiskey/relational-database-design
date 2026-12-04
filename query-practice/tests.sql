-- Expected answers are deliberately specified independently of the query logic.
-- Changes and helper functions are rolled back; demo fixtures remain unchanged.
BEGIN;

CREATE FUNCTION academic._assert_true(condition boolean, label text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    IF condition IS DISTINCT FROM true THEN
        RAISE EXCEPTION 'Assertion failed: %', label;
    END IF;
END;
$$;

CREATE FUNCTION academic._expect_error(statement text, expected_state text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE statement;
    EXCEPTION WHEN OTHERS THEN
        IF SQLSTATE = expected_state THEN RETURN; END IF;
        RAISE;
    END;
    RAISE EXCEPTION 'Expected SQLSTATE %, but statement succeeded', expected_state;
END;
$$;

SELECT academic._assert_true(
    (SELECT count(*) FROM academic.people)=46
    AND (SELECT count(*) FROM academic.students)=39
    AND (SELECT count(*) FROM academic.teachers)=5
    AND (SELECT count(*) FROM academic.enrollments)=41
    AND (SELECT count(*) FROM academic.assessments)=35,
    'fixture cardinalities');

SELECT academic._assert_true(
    (SELECT array_agg(type_id::text || ':' || student_id::text ORDER BY type_id,student_id)
     FROM academic.q01_inner_join)
    = ARRAY['2:200011','2:200011','2:200012','4:200020'],
    'Q01 keeps assessment multiplicity and uses C lexical order');

SELECT academic._assert_true(
    (SELECT array_agg(person_id ORDER BY person_id) FROM academic.q02_left_join)
    = ARRAY[105590,105591,105592]::bigint[]
    AND (SELECT count(*) FROM academic.q02_left_join
         WHERE person_id=105590 AND matching_record_book_number='DEMO-TARGET-RB' AND matching_group_code='TARGET')=1
    AND (SELECT count(*) FROM academic.q02_left_join
         WHERE person_id IN(105591,105592) AND matching_record_book_number IS NULL AND matching_group_code IS NULL)=2,
    'Q02 ON restrictions preserve unmatched left rows and NULLs');
SELECT academic._assert_true(
    (SELECT array_agg(person_id) FROM academic.q02_where_filter)=ARRAY[105590]::bigint[],
    'Q02 original WHERE variant intentionally rejects unmatched rows');

SELECT academic._assert_true((SELECT has_under_20 FROM academic.q03_under_20), 'Q03 has one 19-year-old');
SAVEPOINT age_boundary;
UPDATE academic.people SET birth_date=DATE '2006-01-01' WHERE person_id=200001;
SELECT academic._assert_true(NOT (SELECT has_under_20 FROM academic.q03_under_20),
    'Q03 excludes exact age 20, future birth dates, NULLs and nonstudents');
ROLLBACK TO SAVEPOINT age_boundary;

SELECT academic._assert_true(
    (SELECT count(*) FROM academic.q04_patronymics_exactly_ten)=1
    AND EXISTS (SELECT 1 FROM academic.q04_patronymics_exactly_ten WHERE patronymic='DemoTen' AND student_count=10),
    'Q04 exactly ten distinct students, not nine/eleven; duplicate teachers/enrollments do not multiply');

SELECT academic._assert_true(
    (SELECT array_agg(student_id ORDER BY student_id) FROM academic.q05_group_average)
    = ARRAY[200001,200003]::bigint[]
    AND (SELECT bool_and(average_grade=4 AND numeric_assessment_count=2) FROM academic.q05_group_average)
    AND (SELECT excluded_assessment_count FROM academic.q05_group_average WHERE student_id=200003)=2,
    'Q05 averages all numeric attempts first; duplicates in memberships do not multiply grades');
SELECT academic._assert_true(NOT EXISTS(SELECT 1 FROM academic.q05_group_average WHERE student_id=200002),
    'Q05 [5,1] is not accepted by filtering out the low grade before AVG');
SAVEPOINT reference_empty;
UPDATE academic.assessments SET raw_grade='5x' WHERE student_id IN(200011,200012);
SELECT academic._assert_true(NOT EXISTS(SELECT 1 FROM academic.q05_group_average),
    'Q05 no numeric reference maximum means no qualifying comparison, not zero');
ROLLBACK TO SAVEPOINT reference_empty;

SELECT academic._assert_true(
    (SELECT array_agg(enrollment_id ORDER BY enrollment_id) FROM academic.q06_admissions)
    = ARRAY[301001,301002]::bigint[]
    AND (SELECT array_agg(group_code ORDER BY enrollment_id) FROM academic.q06_admissions)=ARRAY['AD-A','AD-B'],
    'Q06 strict admission date, full/part time, course one, SE program, EXISTS');
SAVEPOINT cancelled_order;
UPDATE academic.admission_orders SET order_state='cancelled' WHERE order_id=3;
SELECT academic._assert_true(EXISTS(SELECT 1 FROM academic.q06_admissions WHERE enrollment_id=301001 AND order_state='cancelled'),
    'Q06 reports order state; the task does not silently filter cancelled orders');
ROLLBACK TO SAVEPOINT cancelled_order;

SELECT academic._assert_true(
    (SELECT array_agg(student_id ORDER BY student_id) FROM academic.q07_excellent_students)=ARRAY[200006,200015]::bigint[]
    AND (SELECT excellent_student_count FROM academic.q07_excellent_count)=2,
    'Q07 numeric five required, neutral allowed, missing/invalid/unsuccessful excluded; no vacuous truth');
SELECT academic._assert_true(
    (SELECT numeric_grade FROM academic.numeric_assessments WHERE assessment_id=127)=0
    AND NOT EXISTS(SELECT 1 FROM academic.numeric_assessments
        WHERE assessment_id IN(117,128,129,204) AND numeric_grade IS NOT NULL)
    AND (SELECT grade_kind FROM academic.numeric_assessments WHERE assessment_id=119)='missing'
    AND (SELECT grade_kind FROM academic.numeric_assessments WHERE assessment_id=121)='unsuccessful',
    'numeric grade parser accepts exactly 0..5, never casts malformed values');

SELECT academic._assert_true(
    (SELECT array_agg(assessment_count ORDER BY week_start) FROM academic.q08_weekly_activity)=ARRAY[17,4,14,0]::bigint[]
    AND (SELECT array_agg(numeric_assessment_count ORDER BY week_start) FROM academic.q08_weekly_activity)=ARRAY[14,4,4,0]::bigint[]
    AND (SELECT array_agg(previous_week_count ORDER BY week_start) FROM academic.q08_weekly_activity)=ARRAY[NULL,17,4,14]::bigint[]
    AND (SELECT array_agg(cumulative_count ORDER BY week_start) FROM academic.q08_weekly_activity)=ARRAY[17,21,35,35]::numeric[]
    AND (SELECT sum(period_share) FROM academic.q08_weekly_activity)=1
    AND EXISTS(SELECT 1 FROM academic.q08_weekly_activity WHERE week_start=DATE '2025-01-27' AND numeric_grade_share IS NULL),
    'Q08 explicit zero week, LAG, ROWS cumulative count, shares and undefined zero-denominator share');

SELECT academic._expect_error($s$INSERT INTO academic.students VALUES (900010,'DEMO-RB-1')$s$,'23505');
SELECT academic._expect_error($s$INSERT INTO academic.teachers VALUES (999999)$s$,'23503');
SELECT academic._expect_error($s$INSERT INTO academic.enrollments VALUES (999999,200001,'4100',DATE '2012-08-31',1)$s$,'23505');
SELECT academic._expect_error($s$INSERT INTO academic.study_plans VALUES (999999,1,1,1,0)$s$,'23514');
SELECT academic._expect_error($s$DELETE FROM academic.people WHERE person_id=200001$s$,'23503');

-- A person may legitimately have both roles; an unlisted person is not a teacher.
INSERT INTO academic.teachers VALUES (200001);
SELECT academic._assert_true(
    (SELECT student_count FROM academic.q04_patronymics_exactly_ten WHERE patronymic='DemoTen')=10,
    'teacher/student overlap is permitted and does not inflate distinct student count');

ROLLBACK;
SELECT 'query-practice: all assertions passed' AS validation;
