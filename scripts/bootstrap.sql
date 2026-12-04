\set ON_ERROR_STOP on
-- Run only against a fresh dedicated database. No DROP statements are used.
\ir ../schema-design/schema.sql
\ir ../schema-design/seed.sql
\ir ../schema-design/functions.sql
\ir ../schema-design/demonstration.sql
\ir ../query-practice/schema.sql
\ir ../query-practice/seed.sql
\ir ../query-practice/queries/01_inner_join.sql
\ir ../query-practice/queries/02_left_join.sql
\ir ../query-practice/queries/03_under_20.sql
\ir ../query-practice/queries/04_patronymics_exactly_ten.sql
\ir ../query-practice/queries/05_group_average.sql
\ir ../query-practice/queries/06_admissions.sql
\ir ../query-practice/queries/07_excellent_students.sql
\ir ../query-practice/queries/08_weekly_activity.sql
\ir ../schema-design/tests.sql
\ir ../query-practice/tests.sql
