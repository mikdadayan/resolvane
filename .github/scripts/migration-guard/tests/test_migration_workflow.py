"""Protect migration-guard.yml migration inspection commands."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPTS = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(SCRIPTS / 'test-support'))
from workflow_steps import workflow_run_step


class MigrationWorkflowTests(unittest.TestCase):
    def test_migration_guard_handles_manual_push_and_initial_commit_histories(self):
        detect = workflow_run_step('migration-guard.yml', 'Detect migration changes')
        inspect = workflow_run_step('migration-guard.yml', 'Check no already-committed migration file was modified or deleted')
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            def git(*args):
                return subprocess.run(['git', *args], cwd=root, check=True, capture_output=True, text=True).stdout.strip()
            def commit(message):
                git('add', '.')
                git('-c', 'user.name=Fixture', '-c', 'user.email=fixture@example.com',
                    '-c', 'commit.gpgsign=false', 'commit', '-qm', message)
                return git('rev-parse', 'HEAD')
            git('init', '-q')
            migration = root / 'server/prisma/migrations/initial/migration.sql'
            migration.parent.mkdir(parents=True)
            migration.write_text('SELECT 1;\n')
            initial = commit('initial migration')
            migration.write_text('SELECT 2;\n')
            modified = commit('invalid edit')
            for event, base, head, accepted in (
                ('workflow_dispatch', '', initial, True),
                ('push', '0' * 40, initial, True),
                ('workflow_dispatch', '', modified, False),
                ('push', initial, modified, False),
                ('pull_request', initial, modified, False),
            ):
                with self.subTest(event=event, head=head):
                    output = root / 'output'
                    output.write_text('')
                    env = {**os.environ, 'BASE': base, 'HEAD': head, 'EVENT_NAME': event,
                           'GITHUB_OUTPUT': str(output)}
                    result = subprocess.run(['bash', '-e', '-o', 'pipefail', '-c', detect], cwd=root, env=env, capture_output=True)
                    self.assertEqual(result.returncode, 0, result.stderr.decode())
                    values = dict(line.split('=', 1) for line in output.read_text().splitlines())
                    self.assertEqual(values['migrations_changed'], 'true')
                    result = subprocess.run(['bash', '-e', '-o', 'pipefail', '-c', inspect], cwd=root,
                                            env={**env, 'BASE': values['base'], 'HEAD': values['head']}, capture_output=True)
                    self.assertEqual(result.returncode == 0, accepted, result.stdout.decode())

if __name__ == '__main__':
    unittest.main()
