"""Protect delivery-testing.yml / changes and its affected-app helper."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from types import SimpleNamespace

SCRIPTS = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(SCRIPTS / 'delivery-testing'))
sys.path.insert(0, str(SCRIPTS / 'test-support'))
from deployment_changes import affected, fingerprint
from deployment_fixture import config


class ChangeTests(unittest.TestCase):
    def setUp(self):
        self.config = config()
        self.head = 'b' * 40
        self.calls = []
        self.turbo_status = 0

    def baseline(self, component):
        return {'component': component, 'environment': 'testing', 'sha': 'a' * 40,
                'config_sha256': fingerprint(component, self.config)}

    def command(self, args):
        self.calls.append(args)
        return SimpleNamespace(returncode=0 if args[0] == 'git' else self.turbo_status, stdout='')

    def test_missing_history_rebuilds_without_running_turbo(self):
        for component in ('backend', 'frontend'):
            self.assertTrue(affected(component, None, self.config, self.head, self.command))
        self.assertEqual(self.calls, [])

    def test_script_entry_point_loads_shared_helpers_from_another_working_directory(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / 'output'
            env = {**os.environ, 'DEPLOYMENT_CONFIG': json.dumps(self.config),
                   'GITHUB_SHA': self.head, 'RUNNER_TEMP': directory, 'GITHUB_OUTPUT': str(output)}
            result = subprocess.run(['python3', str(SCRIPTS / 'delivery-testing/deployment_changes.py')],
                                    cwd=directory, env=env, capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(output.read_text(), 'backend_changed=true\nfrontend_changed=true\n')

    def test_each_component_queries_build_task_since_its_own_deployment(self):
        for component, package in (('backend', '@resolvane/server'), ('frontend', '@resolvane/client')):
            baseline = self.baseline(component)
            baseline['sha'] = 'c' * 40
            self.assertFalse(affected(component, baseline, self.config, self.head, self.command))
            self.assertEqual(self.calls[-1], ['pnpm', 'exec', 'turbo', 'query', 'affected', '--tasks', 'build',
                '--packages', package, '--base', 'c' * 40, '--head', self.head, '--exit-code'])

    def test_turbo_exit_one_means_affected_not_failure(self):
        self.turbo_status = 1
        self.assertTrue(affected('backend', self.baseline('backend'), self.config, self.head, self.command))

    def test_turbo_error_never_skips_a_deployment(self):
        for code in (2, 127):
            self.turbo_status = code
            with self.assertRaises(ValueError):
                affected('backend', self.baseline('backend'), self.config, self.head, self.command)

    def test_backend_config_change_does_not_force_frontend(self):
        changed = config()
        changed['backend_subnet_ids'] = ['subnet-123']
        self.assertTrue(affected('backend', self.baseline('backend'), changed, self.head, self.command))
        self.assertFalse(affected('frontend', self.baseline('frontend'), changed, self.head, self.command))

    def test_shared_endpoint_change_rebuilds_both(self):
        changed = config()
        changed['frontend']['public_url'] = 'https://new.cloudfront.net'
        for component in ('backend', 'frontend'):
            self.assertTrue(affected(component, self.baseline(component), changed, self.head, self.command))

    def test_nonancestor_and_wrong_component_metadata_rebuild(self):
        no_history = lambda args: SimpleNamespace(returncode=1, stdout='')
        self.assertTrue(affected('backend', self.baseline('backend'), self.config, self.head, no_history))
        self.assertTrue(affected('frontend', self.baseline('backend'), self.config, self.head, self.command))

if __name__ == '__main__':
    unittest.main()
