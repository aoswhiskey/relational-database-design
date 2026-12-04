# SQL и проектирование баз данных

[![Проверки](https://github.com/aoswhiskey/relational-database-design/actions/workflows/validate.yml/badge.svg)](https://github.com/aoswhiskey/relational-database-design/actions/workflows/validate.yml)

В этом проекте я проектировал схемы PostgreSQL, писал запросы и разбирался с индексами. Добавил демоданные, ER-диаграммы и проверки результатов.

## Что делал

- Спроектировал схему **world**: персонажи, места, предметы и достижения. Задал ключи, связи и ограничения, написал функцию расчёта расстояния на PL/pgSQL.
- Собрал схему **academic** со студентами, группами, дисциплинами и оценками. Решил восемь задач с JOIN, CTE, EXISTS и оконными функциями.
- Сравнил выполнение двух запросов до и после добавления индексов через `EXPLAIN ANALYZE`.
- Написал SQL-проверки и скрипт запуска в Docker.

| Раздел | Что посмотреть |
|---|---|
| [Проектирование схемы](schema-design/README.md) | ER-диаграмма, таблицы, ограничения и функция PL/pgSQL |
| [Практика запросов](query-practice/README.md) | Восемь SQL-задач и ответы |
| [Индексы и планы выполнения](query-performance/README.md) | Запросы, индексы и методика сравнения |
| [Результаты замеров](reports/performance.md) | Время выполнения и выбранные планы |

![Схема world](schema-design/er-diagram.svg)

Все данные демонстрационные. Замеры сделаны на PostgreSQL 17.11: результат зависит от запроса, размера таблиц и самого стенда.

## Запуск

Нужны Python и запущенный Docker:

```text
python scripts/run_demo.py
```

Скрипт поднимет PostgreSQL, создаст схемы, выполнит запросы и проверки, сохранит результаты и удалит контейнер. Чтобы оставить базу для своих запросов:

```text
python scripts/run_demo.py --keep
```

Команду подключения и имя контейнера скрипт выведет в консоль.

Если PostgreSQL уже установлен, можно создать отдельную базу и загрузить схемы:

```text
createdb rdd_portfolio
psql -X -v ON_ERROR_STOP=1 -d rdd_portfolio -f scripts/bootstrap.sql
```

Стек: PostgreSQL, SQL, PL/pgSQL, Python, Docker, Mermaid.
