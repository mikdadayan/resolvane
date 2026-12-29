"""Protect delivery-testing.yml / result outcomes."""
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


class DeliveryResultTests(unittest.TestCase):
    def test_delivery_result_accepts_only_the_expected_apply_and_deploy_outcomes(self):
        import copy
        script = workflow_run_step('delivery-testing.yml', 'Summarize delivery and reject failed prerequisites')
        def job(result='success', **outputs):
            return {'result': result, 'outputs': outputs}
        base = {name: job() for name in ('application-checks', 'migration-checks', 'infrastructure-checks',
                                        'infrastructure', 'deploy-backend', 'deploy-frontend')}
        base.update(plan=job(has_changes='false'), apply=job('skipped'),
                    changes=job(backend_changed='true', frontend_changed='true'))
        cases = []
        cases.append(('delivery', copy.deepcopy(base), True))
        applied = copy.deepcopy(base)
        applied['plan']['outputs']['has_changes'] = 'true'
        applied['apply'] = job()
        cases.append(('delivery', applied, True))
        infra = copy.deepcopy(base)
        for name in ('infrastructure', 'changes', 'deploy-backend', 'deploy-frontend'):
            infra[name] = job('skipped')
        cases.append(('infrastructure-only', copy.deepcopy(infra), True))
        infra['plan']['outputs']['has_changes'] = 'true'
        infra['apply'] = job()
        cases.append(('infrastructure-only', copy.deepcopy(infra), True))
        infra['deploy-backend'] = job()
        cases.append(('infrastructure-only', infra, False))
        for name in ('application-checks', 'plan', 'infrastructure', 'changes', 'deploy-backend'):
            failed = copy.deepcopy(base)
            failed[name] = job('failure')
            cases.append(('delivery', failed, False))
        skipped_apply = copy.deepcopy(base)
        skipped_apply['plan']['outputs']['has_changes'] = 'true'
        cases.append(('delivery', skipped_apply, False))
        frontend_only = copy.deepcopy(base)
        frontend_only['changes']['outputs']['backend_changed'] = 'false'
        frontend_only['deploy-backend'] = job('skipped')
        cases.append(('delivery', frontend_only, True))
        with tempfile.TemporaryDirectory() as directory:
            for index, (mode, results, expected) in enumerate(cases):
                with self.subTest(mode=mode, index=index):
                    env = {**os.environ, 'RESULTS': json.dumps(results), 'DELIVERY_MODE': mode,
                           'GITHUB_STEP_SUMMARY': str(Path(directory) / 'summary')}
                    result = subprocess.run(['bash', '-e', '-o', 'pipefail', '-c', script], env=env, capture_output=True)
                    self.assertEqual(result.returncode == 0, expected, result.stderr.decode())

if __name__ == '__main__':
    unittest.main()
