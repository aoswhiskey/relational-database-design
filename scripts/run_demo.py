"""Run the SQL portfolio against a fresh, isolated PostgreSQL container.

Only Python's standard library and Docker CLI are needed. No host port is
published; no existing database/container is reused. SQL assertions fail fast.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import io
import json
import math
from pathlib import Path
import statistics
import subprocess
import sys
import time
import uuid

ROOT = Path(__file__).resolve().parents[1]
LABEL = "io.portfolio.rdd.run-id"


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def command(args: list[str], data: bytes | None = None, timeout: int = 120) -> bytes:
    result = subprocess.run(args, input=data, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=timeout)
    if result.returncode:
        raise RuntimeError(f"Command failed: {' '.join(args[:5])}\n{result.stderr.decode('utf-8', errors='replace')}")
    return result.stdout


class Database:
    def __init__(self, image: str):
        self.image = image
        self.token = uuid.uuid4().hex
        self.name = f"rdd-check-{self.token[:12]}"
        self.started = False

    def start(self):
        command(["docker", "info", "--format", "{{.ServerVersion}}"], timeout=30)
        command(["docker", "run", "--detach", "--name", self.name,
                 "--label", f"{LABEL}={self.token}", "--network", "none",
                 "--mount", "type=tmpfs,destination=/var/lib/postgresql/data,tmpfs-size=536870912",
                 "--shm-size", "128m", "-e", "POSTGRES_USER=portfolio",
                 "-e", "POSTGRES_DB=portfolio", "-e", "POSTGRES_PASSWORD=portfolio_demo",
                 self.image], timeout=300)
        self.started = True
        for _ in range(60):
            ready = subprocess.run(["docker", "exec", self.name, "pg_isready", "-h", "127.0.0.1", "-U", "portfolio", "-d", "portfolio"],
                                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10)
            if ready.returncode == 0:
                # The image's temporary init server only has a Unix socket;
                # TCP readiness distinguishes the final database server.
                try:
                    self.scalar("SELECT 1")
                    return
                except RuntimeError:
                    pass
            time.sleep(1)
        raise TimeoutError("PostgreSQL did not become ready in 60 seconds")

    def stop(self):
        if not self.started:
            return
        label = command(["docker", "inspect", "--format", f'{{{{index .Config.Labels "{LABEL}"}}}}', self.name]).decode().strip()
        if label != self.token or not self.name.startswith("rdd-check-"):
            raise RuntimeError("Refusing to remove a container whose ownership does not match this run")
        command(["docker", "rm", "--force", self.name])
        self.started = False

    def sql(self, text: str, *, capture_log: bool = False) -> bytes:
        args = ["docker", "exec", "--env", "PGCLIENTENCODING=UTF8", "--env", "PGOPTIONS=-c statement_timeout=60000",
                "-i", self.name, "psql", "-X", "-q", "-A", "-t", "-v", "ON_ERROR_STOP=1", "-U", "portfolio", "-d", "portfolio"]
        result = subprocess.run(args, input=text.encode("utf-8"), stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=120)
        if result.returncode:
            raise RuntimeError(result.stderr.decode("utf-8", errors="replace"))
        return result.stdout + (result.stderr if capture_log else b"")

    def file(self, path: Path) -> bytes:
        return self.sql(path.read_text(encoding="utf-8-sig"), capture_log=True)

    def scalar(self, query: str) -> str:
        return self.sql(query.rstrip("; ") + ";").decode("utf-8").strip()

    def copy(self, query: str) -> bytes:
        return self.sql(f"COPY ({query.rstrip('; ' + chr(10))}) TO STDOUT WITH (FORMAT CSV, HEADER TRUE);")


def write_json(path: Path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def write_csv(path: Path, rows: list[dict]):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def fingerprint(content: bytes) -> dict:
    rows = list(csv.reader(io.StringIO(content.decode("utf-8"))))
    return {"rows": len(rows) - 1, "sha256_ordered_csv": sha256(content), "columns": rows[0], "preview": rows[:21]}


def explain_summary(document: list) -> dict:
    root = document[0]
    plan = root["Plan"]
    nodes, indexes = [], []

    def visit(node):
        nodes.append(node["Node Type"])
        if "Index Name" in node:
            indexes.append(node["Index Name"])
        for child in node.get("Plans", []):
            visit(child)

    visit(plan)
    return {"execution_ms": root["Execution Time"], "planning_ms": root["Planning Time"],
            "actual_rows": plan["Actual Rows"] * plan["Actual Loops"],
            # Parent buffers include descendant work: never sum the plan tree.
            "shared_hit_blocks": plan.get("Shared Hit Blocks", 0),
            "shared_read_blocks": plan.get("Shared Read Blocks", 0),
            "temp_read_blocks": plan.get("Temp Read Blocks", 0),
            "temp_written_blocks": plan.get("Temp Written Blocks", 0),
            "node_types": list(dict.fromkeys(nodes)), "index_names": list(dict.fromkeys(indexes))}


def test_distance_outputs(database: Database) -> list[dict]:
    actual = json.loads(database.scalar("""SELECT json_agg(t) FROM (VALUES
        (1, world.calculate_place_distance(1,2,'K')),
        (2, world.calculate_place_distance(1,3,'K')),
        (3, world.calculate_place_distance(1,4,'K')),
        (4, world.calculate_place_distance(1,2,'M')),
        (5, world.calculate_place_distance(1,1,'K')),
        (6, world.calculate_place_distance(1,5,'K'))
        ) AS t(test_id,value)"""))
    expected = [5.0, 12.0, 13.0, 5 / 1.609344, 0.0, 0.0]
    for row, value in zip(actual, expected, strict=True):
        if row["value"] is None or not math.isclose(float(row["value"]), value, rel_tol=0, abs_tol=1e-12):
            raise AssertionError(f"Independent distance check failed: {row}")
        row["expected"] = value
    return actual


def export_queries(database: Database, results: Path) -> list[dict]:
    views = json.loads(database.scalar("""SELECT json_agg(table_name ORDER BY table_name)
        FROM information_schema.views WHERE table_schema='academic' AND table_name LIKE 'q%'"""))
    summaries = []
    for name in views:
        # Names come from our catalog, not user input. Defensive validation keeps
        # the generated identifier interpolation narrow and explicit.
        if not name.replace("_", "").isalnum():
            raise ValueError("Unexpected demo view name")
        columns = json.loads(database.scalar(
            "SELECT json_agg(column_name ORDER BY ordinal_position) "
            "FROM information_schema.columns WHERE table_schema='academic' "
            f"AND table_name='{name}'"))
        order_by = ", ".join(str(i + 1) for i in range(len(columns)))
        content = database.copy(f'SELECT * FROM academic."{name}" ORDER BY {order_by}')
        target = results / "queries" / f"{name}.csv"
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(content)
        info = fingerprint(content)
        summaries.append({"view": f"academic.{name}", "rows": info["rows"], "sha256_ordered_csv": info["sha256_ordered_csv"]})
    return summaries


def export_catalog(database: Database, results: Path):
    columns = database.copy("""SELECT c.table_schema,c.table_name,c.ordinal_position,c.column_name,
        c.data_type,c.udt_name,c.is_nullable,c.is_identity,c.column_default
        FROM information_schema.columns c JOIN information_schema.tables t
        ON t.table_schema=c.table_schema AND t.table_name=c.table_name
        WHERE c.table_schema IN ('world','academic') AND t.table_type='BASE TABLE'
        ORDER BY c.table_schema,c.table_name,c.ordinal_position""")
    constraints = database.copy("""SELECT n.nspname AS schema_name,t.relname AS table_name,
        c.conname AS constraint_name,c.contype AS constraint_type,pg_get_constraintdef(c.oid) AS definition
        FROM pg_constraint c JOIN pg_class t ON t.oid=c.conrelid
        JOIN pg_namespace n ON n.oid=t.relnamespace WHERE n.nspname IN ('world','academic')
        ORDER BY n.nspname,t.relname,c.conname""")
    (results / "columns.csv").write_bytes(columns)
    (results / "constraints.csv").write_bytes(constraints)


def benchmark(database: Database, results: Path) -> list[dict]:
    directory = ROOT / "query-performance"
    config = json.loads((directory / "metadata.json").read_text(encoding="utf-8"))
    for name in ["schema.sql", "seed.sql"]:
        database.file(directory / name)
    for table, count in config["row_counts"].items():
        if int(database.scalar(f"SELECT count(*) FROM {table}")) != count:
            raise AssertionError(f"Unexpected benchmark fixture size: {table}")
    database.sql("VACUUM (ANALYZE);")
    before_indexes = database.copy("SELECT tablename,indexname,indexdef FROM pg_indexes WHERE schemaname='portfolio_bench' ORDER BY indexname")
    (results / "performance/indexes_before.csv").parent.mkdir(parents=True, exist_ok=True)
    (results / "performance/indexes_before.csv").write_bytes(before_indexes)
    runs, fingerprints = [], {}
    for phase in ["before", "after"]:
        if phase == "after":
            database.file(directory / "indexes.sql")
            database.sql("VACUUM (ANALYZE);")
        for definition in config["queries"]:
            query_id = definition["id"]
            query = (directory / definition["file"]).read_text(encoding="utf-8").strip().rstrip(";")
            content = database.copy(query)
            actual = fingerprint(content)
            if actual["rows"] != definition["expected_count"] or actual["rows"] == 0:
                raise AssertionError(f"Unexpected/empty result: {phase}/{query_id}")
            current = {k: v for k, v in actual.items() if k != "preview"}
            if phase == "before":
                fingerprints[query_id] = current
                with (results / f"performance/{query_id}_preview.csv").open("w", encoding="utf-8", newline="") as stream:
                    csv.writer(stream, lineterminator="\n").writerows(actual["preview"])
            elif fingerprints[query_id] != current:
                raise AssertionError(f"Adding indexes changed query output: {query_id}")
            statement = "EXPLAIN (ANALYZE, BUFFERS, SETTINGS, FORMAT JSON) " + query + ";"
            database.sql(statement)  # One unrecorded warmup, same query and settings.
            for repetition in range(1, 6):
                plan = json.loads(database.sql(statement).decode("utf-8"))
                summary = explain_summary(plan)
                if summary["actual_rows"] != actual["rows"]:
                    raise AssertionError("EXPLAIN actual rows disagree with complete result")
                write_json(results / f"performance/plans/{query_id}_{phase}_{repetition}.json", plan)
                runs.append({"query": query_id, "phase": phase, "repetition": repetition, **summary})
    write_json(results / "performance/result_fingerprints.json", fingerprints)
    after_indexes = database.copy("SELECT tablename,indexname,indexdef FROM pg_indexes WHERE schemaname='portfolio_bench' ORDER BY indexname")
    (results / "performance/indexes_after.csv").write_bytes(after_indexes)
    (results / "performance/relation_sizes.csv").write_bytes(database.copy("""SELECT c.relname,c.relkind,
        pg_relation_size(c.oid) AS bytes FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
        WHERE n.nspname='portfolio_bench' AND c.relkind IN ('r','i') ORDER BY c.relkind,c.relname"""))
    write_json(results / "performance/runs.json", runs)
    summaries = []
    for definition in config["queries"]:
        grouped = {phase: [r for r in runs if r["query"] == definition["id"] and r["phase"] == phase] for phase in ["before", "after"]}
        row = {"query": definition["id"], "label": definition["label"], "result_rows": definition["expected_count"],
               "result_equal": True, "sql_sha256": sha256((directory / definition["file"]).read_bytes())}
        for phase, entries in grouped.items():
            times = [r["execution_ms"] for r in entries]
            row.update({f"{phase}_median_ms": statistics.median(times), f"{phase}_min_ms": min(times), f"{phase}_max_ms": max(times),
                        f"{phase}_node_types": " / ".join(entries[0]["node_types"]),
                        f"{phase}_index_names": " / ".join(entries[0]["index_names"])})
        summaries.append(row)
    write_csv(results / "performance/summary.csv", summaries)
    return summaries


def build_report(summaries: list[dict], environment: dict):
    lines = ["# Измерение планов выполнения", "", "Проверены два запроса до и после добавления индексов на одном синтетическом наборе. Время ниже относится к этому локальному запуску; на рабочей базе результат может быть другим.", "",
             f"PostgreSQL: {environment['server_version']}. Один прогрев и пять измерений EXPLAIN ANALYZE на вариант; значения ниже — медиана и диапазон Execution Time, мс.", "",
             "| Запрос | Строк результата | До: медиана [min; max], мс | После: медиана [min; max], мс | Результат |", "|---|---:|---:|---:|---|"]
    for row in summaries:
        lines.append(f"| {row['query']} | {row['result_rows']} | {row['before_median_ms']:.3f} [{row['before_min_ms']:.3f}; {row['before_max_ms']:.3f}] | {row['after_median_ms']:.3f} [{row['after_min_ms']:.3f}; {row['after_max_ms']:.3f}] | Полностью совпал |")
    for row in summaries:
        lines += ["", f"## {row['query']}: {row['label']}", "", f"До: {row['before_node_types']}; индексы: {row['before_index_names'] or 'не использовались'}. После: {row['after_node_types']}; индексы: {row['after_index_names'] or 'не использовались'}."]
    lines += ["", "## Условия измерения", "", "Состояние «до» уже содержит PK/UNIQUE-индексы. Добавлены только индексы-кандидаты. SQL и данные не изменялись; проверены полные упорядоченные результаты (число строк и SHA-256 CSV), а не только count. В CSV-превью сохранены первые 20 строк, fingerprints относятся к полным результатам.", "",
              "Оба варианта измерялись после VACUUM ANALYZE и прогрева. Сначала измерен baseline, затем вариант с индексами; системный/серверный кэш между ними не очищался. Это локальная демонстрация изменения плана, не рандомизированный benchmark и не cold-cache сравнение. Размеры индексов, план, CPU, параллелизм и распределение данных влияют на результат. При широком отборе Seq Scan может оказаться быстрее индексного доступа.", "",
              "По пяти прогонам статистическая значимость различий не оценивалась. Измеряется серверное Execution Time с накладными расходами EXPLAIN, без передачи полного результата клиенту. Planning Time и buffers сохранены отдельно. Блоки берутся у корневого узла: показатели потомков не суммируются повторно.", "",
              "[Методика](../query-performance/README.md) · [таблица замеров](../results/performance/summary.csv) · [все прогоны](../results/performance/runs.json) · [JSON-планы](../results/performance/plans/) · [окружение](../results/environment.json)", ""]
    target = ROOT / "reports/performance.md"
    target.parent.mkdir(exist_ok=True)
    target.write_text("\n".join(lines), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--image", default="postgres:17-alpine", help="PostgreSQL image (recorded in results)")
    parser.add_argument("--keep", action="store_true", help="Keep this run's isolated container for manual SQL exploration")
    args = parser.parse_args()
    database = Database(args.image)
    results = ROOT / "results"
    (results / "tests").mkdir(parents=True, exist_ok=True)
    succeeded = False
    try:
        print("Starting an isolated PostgreSQL container...", flush=True)
        database.start()
        environment = {"server_version": database.scalar("SHOW server_version"), "server_version_full": database.scalar("SELECT version()"),
                       "image_requested": args.image, "image_id": command(["docker", "inspect", "--format", "{{.Image}}", database.name]).decode().strip(),
                       "image_repo_digests": json.loads(command(["docker", "image", "inspect", "--format", "{{json .RepoDigests}}", args.image]).decode()),
                       "network": "none; no host ports; Unix-socket psql inside container", "storage": "fresh tmpfs, 512 MiB", "repetitions": 5, "warmups_per_query_per_phase": 1,
                       "settings": json.loads(database.scalar("SELECT json_object_agg(name,json_build_object('setting',setting,'unit',unit,'source',source)) FROM pg_settings WHERE name IN ('block_size','shared_buffers','work_mem','random_page_cost','seq_page_cost','effective_cache_size','max_parallel_workers_per_gather','jit','server_encoding')")),
                       "database_locale": json.loads(database.scalar("SELECT json_build_object('collation',datcollate,'ctype',datctype) FROM pg_database WHERE datname=current_database()")),
                       "sql_sha256": {str(p.relative_to(ROOT)).replace('\\', '/'): sha256(p.read_bytes())
                                      for folder in ['schema-design','query-practice','query-performance']
                                      for p in sorted((ROOT / folder).rglob('*.sql'))},
                       "fixture_metadata_sha256": sha256((ROOT / 'query-performance/metadata.json').read_bytes())}
        for folder, files in [("schema-design", ["schema.sql", "seed.sql", "functions.sql", "demonstration.sql"]), ("query-practice", ["schema.sql", "seed.sql"])]:
            for filename in files:
                database.file(ROOT / folder / filename)
        for query in sorted((ROOT / "query-practice/queries").glob("*.sql")):
            database.file(query)
        print("Running SQL constraint/function/query assertions...", flush=True)
        for folder in ["schema-design", "query-practice"]:
            log = database.file(ROOT / folder / "tests.sql")
            (results / "tests" / f"{folder}.txt").write_bytes(log)
        distances = test_distance_outputs(database)
        write_json(results / "tests/distance_checks.json", distances)
        query_summaries = export_queries(database, results)
        write_json(results / "query_results.json", query_summaries)
        export_catalog(database, results)
        print(command([sys.executable, str(ROOT / 'scripts/render_academic_diagram.py')]).decode().strip(), flush=True)
        print("Measuring two non-empty queries before/after candidate indexes...", flush=True)
        summaries = benchmark(database, results)
        write_json(results / "environment.json", environment)
        build_report(summaries, environment)
        write_json(results / "validation.json", {"sql_assertion_suites": ["schema-design", "query-practice"], "status": "passed", "independent_distance_checks": len(distances),
            "exported_query_views": len(query_summaries), "performance_queries": len(summaries), "measured_explain_plans": 20,
            "note": "These checks verify the synthetic demo and stated assumptions; they do not prove all real-world functional dependencies or performance."})
        succeeded = True
        print("PASS: SQL assertions, exported results, 20 plans and before/after result equality", flush=True)
        if args.keep:
            print(f"Kept container {database.name}. Connect: docker exec -it {database.name} psql -U portfolio -d portfolio")
    finally:
        if database.started and not (args.keep and succeeded):
            database.stop()
            print("Removed only this run's temporary PostgreSQL container", flush=True)


if __name__ == "__main__":
    main()
