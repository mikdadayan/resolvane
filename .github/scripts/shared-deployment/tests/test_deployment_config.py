"""Protect settings shared by coordinator exports and app deployment records."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPTS = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(SCRIPTS / 'shared-deployment'))
sys.path.insert(0, str(SCRIPTS / 'test-support'))
from deployment_config import validate
from deployment_fixture import config


class ContractTests(unittest.TestCase):
    def test_valid_selected_contract(self):
        self.assertEqual(validate(config()), config())

    def test_workflow_entry_point_reads_stdin_and_exports_the_selected_settings(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / 'output'
            result = subprocess.run(['python3', str(SCRIPTS / 'shared-deployment/deployment_config.py')],
                                    input=json.dumps(config()), cwd=directory,
                                    env={**os.environ, 'GITHUB_OUTPUT': str(output)},
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(json.loads(output.read_text().removeprefix('config=')), config())

    def test_rejects_missing_and_extra_fields(self):
        for field in config():
            item = config()
            del item[field]
            with self.subTest(field=field), self.assertRaises(ValueError):
                validate(item)
        item = config()
        item['secret_value'] = 'not-allowed'
        with self.assertRaises(ValueError):
            validate(item)

    def test_rejects_wrong_account_region_and_injected_identifier(self):
        for key, value in [('account_id', '111111111111'), ('region', 'us-west-2')]:
            item = config()
            item[key] = value
            with self.subTest(key=key), self.assertRaises(ValueError):
                validate(item)
        item = config()
        item['backend']['container_name'] = 'backend\nEVIL=1'
        with self.assertRaises(ValueError):
            validate(item)

    def test_rejects_invalid_origin(self):
        for url in ('http://example.net', 'https://example.net/path', 'https://user:password@example.net', 'https://example.net?secret=1', 'https://example.net\nEVIL=1'):
            item = config()
            item['frontend']['public_url'] = url
            with self.subTest(url=url), self.assertRaises(ValueError):
                validate(item)

if __name__ == '__main__':
    unittest.main()
