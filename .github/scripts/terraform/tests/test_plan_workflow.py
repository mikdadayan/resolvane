"""Protect terraform-plan.yml exit-code handling and private plan uploads."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPTS = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(SCRIPTS / 'test-support'))
from workflow_steps import workflow_run_step


class PlanWorkflowTests(unittest.TestCase):
    def test_plan_exit_codes_do_not_turn_differences_into_failure(self):
        script = workflow_run_step('terraform-plan.yml', 'Plan testing infrastructure changes')
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            binary = root / 'terraform'
            binary.write_text('#!/bin/sh\nexit "$TEST_PLAN_STATUS"\n')
            binary.chmod(0o755)
            for status, flag in ((0, 'false'), (2, 'true'), (1, None)):
                output = root / f'output-{status}'
                env = {**os.environ, 'PATH': str(root) + os.pathsep + os.environ['PATH'],
                       'GITHUB_OUTPUT': str(output), 'TEST_PLAN_STATUS': str(status)}
                result = subprocess.run(['bash', '-e', '-o', 'pipefail', '-c', script], cwd=root, env=env, capture_output=True)
                self.assertEqual(result.returncode, 0 if flag else 1)
                if flag:
                    self.assertEqual(output.read_text().strip(), f'has_changes={flag}')
                else:
                    self.assertFalse(output.exists())

    def test_upload_uses_exact_run_attempt_commit_and_summary_fields(self):
        script = workflow_run_step('terraform-plan.yml', 'Preserve the exact plan in private S3 storage')
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            binary = root / 'aws'
            binary.write_text('#!/bin/sh\nprintf "%s\\n" "version-123"\n')
            binary.chmod(0o755)
            (root / 'testing.tfplan').write_bytes(b'offline-plan-fixture')
            env = {**os.environ, 'PATH': str(root) + os.pathsep + os.environ['PATH'],
                   'PLAN_BUCKET': 'testing-plan-bucket', 'GITHUB_RUN_ID': '123', 'GITHUB_RUN_ATTEMPT': '2',
                   'GITHUB_SHA': 'a' * 40, 'GITHUB_OUTPUT': str(root / 'output'), 'GITHUB_STEP_SUMMARY': str(root / 'summary')}
            result = subprocess.run(['bash', '-e', '-o', 'pipefail', '-c', script], cwd=root, env=env, capture_output=True)
            self.assertEqual(result.returncode, 0, result.stderr.decode())
            summary = (root / 'summary').read_text()
            self.assertIn('plans/testing/123/2/' + 'a' * 40 + '/testing.tfplan', summary)
            for field in ('plan_run_id', 'plan_version_id', 'plan_checksum_sha256'):
                self.assertIn('`' + field + '`', summary)
            self.assertIn('`123`', summary)
            self.assertIn('`version-123`', summary)

if __name__ == '__main__':
    unittest.main()
