"""Protect terraform-apply.yml exact saved-plan verification before Apply."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPTS = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(SCRIPTS / 'test-support'))
from workflow_steps import workflow_run_step


class SavedPlanVerificationTests(unittest.TestCase):
    def test_actual_download_verifies_version_contents_and_source_without_github_lookup(self):
        import base64
        import hashlib
        script = workflow_run_step('terraform-apply.yml', 'Download and verify the exact private saved plan')
        payload = 'offline-plan-fixture'
        checksum = base64.b64encode(hashlib.sha256(payload.encode()).digest()).decode()
        cases = ('valid', 'dash-version', 'wrong-version', 'corrupt-file', 'wrong-s3-checksum', 'wrong-source', 'incomplete')
        for case in cases:
            with self.subTest(case=case), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                version = '-version-123' if case == 'dash-version' else 'version-123'
                metadata = {'VersionId': version, 'ContentLength': len(payload), 'ChecksumSHA256': checksum,
                            'Metadata': {'commit': 'a' * 40, 'run-id': '123', 'run-attempt': '1'}}
                downloaded = payload
                if case == 'wrong-version': metadata['VersionId'] = 'other'
                if case == 'corrupt-file': downloaded = 'x' * len(payload)
                if case == 'wrong-s3-checksum': metadata['ChecksumSHA256'] = 'other'
                if case == 'wrong-source': metadata['Metadata']['commit'] = 'b' * 40
                if case == 'incomplete': metadata['ContentLength'] += 1
                aws = root / 'aws'
                aws.write_text('#!/usr/bin/env python3\nimport os,sys\nfrom pathlib import Path\n'
                               'Path(sys.argv[-1]).write_text(os.environ["FIXTURE_PAYLOAD"])\n'
                               'print(os.environ["FIXTURE_METADATA"])\n')
                aws.chmod(0o755)
                env = {**os.environ, 'PATH': str(root) + os.pathsep + os.environ['PATH'],
                       'PLAN_BUCKET': 'testing-plan-bucket', 'PLAN_KEY': 'plans/testing/123/1/' + 'a' * 40 + '/testing.tfplan',
                       'PLAN_VERSION_ID': version, 'PLAN_CHECKSUM_SHA256': checksum,
                       'PLAN_SOURCE_SHA': 'a' * 40, 'PLAN_RUN_ID': '123', 'PLAN_RUN_ATTEMPT': '1',
                       'PLAN_METADATA_PATH': str(root / 'metadata'), 'GITHUB_STEP_SUMMARY': str(root / 'summary'),
                       'FIXTURE_METADATA': json.dumps(metadata), 'FIXTURE_PAYLOAD': downloaded}
                result = subprocess.run(['bash', '-e', '-o', 'pipefail', '-c', script], cwd=root, env=env, capture_output=True)
                if case in ('valid', 'dash-version'):
                    self.assertEqual(result.returncode, 0, result.stderr.decode())
                    self.assertNotIn(payload, (root / 'summary').read_text())
                else:
                    self.assertNotEqual(result.returncode, 0)

if __name__ == '__main__':
    unittest.main()
