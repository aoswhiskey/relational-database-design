# Индексы и планы выполнения

В этом разделе я сравнивал два запроса до и после добавления индексов. Смотрел время выполнения и планы через `EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)`.

## Стенд

Использовал отдельную схему PostgreSQL с вымышленными данными:

| Таблица | Строк |
|---|---:|
| `assessment_types` | 5 |
| `people` | 40 000 |
| `enrollments` | 40 000 |
| `assessments` | 250 000 |

Данные создаются скриптом `seed.sql`. В каждом запуске состав таблиц одинаковый.

## Что сравнивал

- [Запрос 1](queries/01_assessment_type_range.sql): фильтр по типу и диапазону ID оценки, результат — 31 999 строк.
- [Запрос 2](queries/02_patronymic_enrollments.sql): поиск людей по коду отчества и зачислениям, результат — 267 строк.

Добавил три индекса:

```text
assessments(type_id, assessment_id) INCLUDE (assessed_on)
people(patronymic, person_id) INCLUDE (last_name)
enrollments(person_id) INCLUDE (enrolled_on, enrollment_id)
```

Сначала выполняю запросы без этих индексов, затем с ними. В обеих частях есть прогрев и пять замеров. Скрипт проверяет, что результаты запросов совпадают. План PostgreSQL выбирает сам.

## Результаты

[Отчёт](../reports/performance.md) · [Время и разброс замеров](../results/performance/summary.csv) · [JSON-планы](../results/performance/plans/) · [Повторный запуск](../reports/repeat-check.md)

Ускорение зависит от запроса и данных. Замеры сделаны локально после прогрева; влияние кэша полностью не исключено. Все три индекса добавляются вместе, поэтому отдельный вклад каждого здесь не измерен.

Запуск — `python scripts/run_demo.py` из корня проекта.
