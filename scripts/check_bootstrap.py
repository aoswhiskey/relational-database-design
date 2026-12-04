"""Verify the documented psql -f bootstrap path in a second fresh database."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from scripts.run_demo import Database, command


def main():
    database = Database('postgres:17-alpine')
    try:
        database.start()
        command(['docker','exec',database.name,'mkdir','-p','/tmp/rdd-bootstrap/scripts'])
        for folder in ['schema-design','query-practice']:
            command(['docker','cp',str(ROOT/folder),database.name+':/tmp/rdd-bootstrap/'+folder])
        command(['docker','cp',str(ROOT/'scripts/bootstrap.sql'),database.name+':/tmp/rdd-bootstrap/scripts/bootstrap.sql'])
        output = command(['docker','exec','--env','PGCLIENTENCODING=UTF8',database.name,
                          'psql','-X','-q','-v','ON_ERROR_STOP=1','-U','portfolio','-d','portfolio',
                          '-f','/tmp/rdd-bootstrap/scripts/bootstrap.sql'])
        if int(database.scalar('SELECT count(*) FROM academic.people')) != 46:
            raise AssertionError('Bootstrap did not load the complete fixture')
        if float(database.scalar('SELECT world.calculate_place_distance(1,2)')) != 5:
            raise AssertionError('Bootstrap function output disagrees with expected distance')
        try:
            database.file(ROOT/'schema-design/schema.sql')
        except RuntimeError as error:
            if 'already exists' not in str(error): raise
        else:
            raise AssertionError('Repeated schema creation must fail instead of overwriting')
        if int(database.scalar('SELECT count(*) FROM academic.people')) != 46:
            raise AssertionError('Duplicate schema attempt changed demo data')
        target=ROOT/'results/tests/bootstrap.txt'
        target.parent.mkdir(parents=True,exist_ok=True)
        target.write_bytes(output+b'\nPASS: psql -f bootstrap, SQL assertions, safe duplicate rejection\n')
        print('PASS: psql -f bootstrap and safe duplicate-schema rejection')
    finally:
        database.stop()


if __name__ == '__main__':
    main()
