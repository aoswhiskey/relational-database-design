"""Focused tests for result fingerprints, EXPLAIN interpretation and cleanup guard."""
import unittest
from unittest.mock import patch

from scripts.run_demo import Database, explain_summary, fingerprint


class VerificationHelperTests(unittest.TestCase):
    def test_csv_counts_records_not_physical_lines_and_keeps_duplicates(self):
        data = b'id,label\n1,"line one\nline two"\n1,"line one\nline two"\n'
        result = fingerprint(data)
        self.assertEqual(result['rows'], 2)
        self.assertEqual(result['columns'], ['id', 'label'])
        self.assertEqual(len(result['preview']), 3)

    def test_hash_distinguishes_csv_null_empty_and_different_results(self):
        self.assertNotEqual(fingerprint(b'x\n\n')['sha256_ordered_csv'], fingerprint(b'x\n""\n')['sha256_ordered_csv'])
        self.assertNotEqual(fingerprint(b'x\n1\n')['sha256_ordered_csv'], fingerprint(b'x\n2\n')['sha256_ordered_csv'])

    def test_explain_parent_buffers_are_not_double_counted(self):
        summary = explain_summary([{'Execution Time': 3.2, 'Planning Time': .4, 'Plan': {
            'Node Type': 'Nested Loop', 'Actual Rows': 7, 'Actual Loops': 1, 'Shared Hit Blocks': 10,
            'Plans': [{'Node Type': 'Index Scan', 'Index Name': 'example_idx', 'Actual Rows': 7,
                       'Actual Loops': 1, 'Shared Hit Blocks': 8}]}}])
        self.assertEqual(summary['shared_hit_blocks'], 10)
        self.assertEqual(summary['actual_rows'], 7)
        self.assertEqual(summary['index_names'], ['example_idx'])
        self.assertEqual(summary['node_types'], ['Nested Loop', 'Index Scan'])

    def test_top_level_loops_and_default_buffer_fields(self):
        result = explain_summary([{'Execution Time': .3, 'Planning Time': .1,
            'Plan': {'Node Type': 'Result', 'Actual Rows': 2, 'Actual Loops': 3}}])
        self.assertEqual(result['actual_rows'], 6)
        self.assertEqual(result['shared_read_blocks'], 0)
        self.assertEqual(result['index_names'], [])

    @patch('scripts.run_demo.command', return_value=b'not-this-run')
    def test_cleanup_refuses_container_without_matching_ownership(self, mocked):
        database = Database('postgres:17-alpine')
        database.started = True
        with self.assertRaises(RuntimeError): database.stop()
        self.assertEqual(mocked.call_count, 1)  # inspect only, never rm
        self.assertNotIn('rm', mocked.call_args.args[0])


if __name__ == '__main__':
    unittest.main()
