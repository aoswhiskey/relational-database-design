"""Generate a Mermaid ER source from the validated PostgreSQL catalog export."""

import csv
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def build():
    with (ROOT / 'results/columns.csv').open(encoding='utf-8', newline='') as stream:
        columns = [r for r in csv.DictReader(stream) if r['table_schema'] == 'academic']
    with (ROOT / 'results/constraints.csv').open(encoding='utf-8', newline='') as stream:
        constraints = [r for r in csv.DictReader(stream) if r['schema_name'] == 'academic']
    tables = sorted({r['table_name'] for r in columns})
    primary = {}
    foreign = {}
    edges = []
    for constraint in constraints:
        table, definition = constraint['table_name'], constraint['definition']
        if constraint['constraint_type'] == 'p':
            primary[table] = re.search(r'PRIMARY KEY \(([^)]+)\)', definition).group(1).split(', ')
        if constraint['constraint_type'] == 'f':
            match = re.search(r'FOREIGN KEY \(([^)]+)\) REFERENCES academic\.([a-z_]+)\(([^)]+)\)', definition)
            if not match:
                raise ValueError(f'Unrecognized catalog foreign key: {definition}')
            child, parent, target = match.groups()
            foreign.setdefault(table, []).append(child)
            edges.append((parent, table, child))
    lines = ['erDiagram']
    for table in tables:
        lines += [f'    {table} {{']
        for column in [c for c in columns if c['table_name'] == table]:
            name = column['column_name']
            keys = []
            if name in primary.get(table, []): keys.append('PK')
            if name in foreign.get(table, []): keys.append('FK')
            suffix = ' ' + ','.join(keys) if keys else ''
            lines.append(f"        {column['udt_name']} {name}{suffix}")
        lines.append('    }')
    for parent, child, column in sorted(edges):
        # A role's PK is also its FK: a person has at most one row per role.
        cardinality = 'o|' if primary.get(child) == [column] else 'o{'
        lines.append(f'    {parent} ||--{cardinality} {child} : "{column}"')
    text = '\n'.join(lines) + '\n'
    (ROOT / 'query-practice/er-diagram.mmd').write_text(text, encoding='utf-8')
    readme = ROOT / 'query-practice/README.md'
    body = readme.read_text(encoding='utf-8')
    body = re.sub(r'<!-- ER_DIAGRAM_START -->[\s\S]*?<!-- ER_DIAGRAM_END -->',
                  '<!-- ER_DIAGRAM_START -->\n```mermaid\n' + text + '```\n<!-- ER_DIAGRAM_END -->', body)
    readme.write_text(body, encoding='utf-8')
    print(f'Generated academic ER: {len(tables)} tables, {len(edges)} foreign keys')


if __name__ == '__main__':
    build()
