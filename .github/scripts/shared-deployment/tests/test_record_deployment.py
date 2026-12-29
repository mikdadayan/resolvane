"""Protect the record job shared by backend and frontend deployments."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPTS = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(SCRIPTS / 'test-support'))
from deployment_fixture import config


class DeploymentRecordTests(unittest.TestCase):
    def test_recording_contains_only_deployment_metadata(self):
        with tempfile.TemporaryDirectory() as directory:
            env = {**os.environ, 'COMPONENT': 'backend', 'DEPLOYMENT_CONFIG': json.dumps(config()),
                   'DEPLOYED_SHA': 'a' * 40, 'RUNNER_TEMP': directory,
                   'ARTIFACT': config()['backend_repository_url'] + '@sha256:' + 'b' * 64}
            result = subprocess.run(['python3', str(SCRIPTS / 'shared-deployment/record_deployment.py')], env=env, capture_output=True)
            self.assertEqual(result.returncode, 0, result.stderr.decode())
            data = json.loads((Path(directory) / 'deployed-backend/deployment.json').read_text())
            self.assertEqual(set(data), {'component', 'environment', 'sha', 'artifact', 'config_sha256'})
            self.assertEqual(data['sha'], 'a' * 40)
            self.assertEqual(data['artifact'], env['ARTIFACT'])

if __name__ == '__main__':
    unittest.main()
