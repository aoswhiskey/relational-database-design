-- A coherent analytical extension on the same academic events: activity by week,
-- an explicitly empty calendar week, LAG, cumulative count and period share.
CREATE OR REPLACE VIEW academic.q08_weekly_activity AS
WITH calendar AS (
    SELECT d::date AS week_start
    FROM generate_series(TIMESTAMP '2025-01-06', TIMESTAMP '2025-01-27', INTERVAL '1 week') AS g(d)
), weekly AS (
    SELECT c.week_start, count(a.assessment_id) AS assessment_count,
           count(a.numeric_grade) AS numeric_assessment_count
    FROM calendar AS c
    LEFT JOIN academic.numeric_assessments AS a
           ON a.occurred_on >= c.week_start AND a.occurred_on < c.week_start + 7
    GROUP BY c.week_start
), windowed AS (
    SELECT w.*,
           lag(assessment_count) OVER (ORDER BY week_start) AS previous_week_count,
           sum(assessment_count) OVER (ORDER BY week_start ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_count,
           sum(assessment_count) OVER () AS period_count
    FROM weekly AS w
)
SELECT week_start, assessment_count, numeric_assessment_count, previous_week_count,
       assessment_count - previous_week_count AS change_from_previous_week,
       cumulative_count,
       assessment_count::numeric / nullif(period_count, 0) AS period_share,
       numeric_assessment_count::numeric / nullif(assessment_count, 0) AS numeric_grade_share
FROM windowed;

SELECT * FROM academic.q08_weekly_activity ORDER BY week_start;
