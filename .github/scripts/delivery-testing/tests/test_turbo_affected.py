"""Exercise the pinned Turbo binary against real disposable Git histories."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[4]
TURBO = ROOT / 'node_modules/.bin/turbo'


@unittest.skipUnless(TURBO.exists(), 'Install root dependencies to test the pinned Turborepo binary')
class TurboAffectedTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.root = Path(self.directory.name)
        self.env = {**os.environ, 'TURBO_TELEMETRY_DISABLED': '1'}
        self.write('package.json', json.dumps({'name': 'fixture', 'private': True, 'packageManager': 'pnpm@10.34.9'}))
        self.write('pnpm-workspace.yaml', 'packages:\n  - server\n  - client\n  - core\n')
        self.write('pnpm-lock.yaml', '''lockfileVersion: '9.0'
settings:
  autoInstallPeers: true
  excludeLinksFromLockfile: false
importers:
  .: {}
  core: {}
  server:
    dependencies:
      '@fixture/core':
        specifier: workspace:*
        version: link:../core
  client:
    dependencies:
      '@fixture/core':
        specifier: workspace:*
        version: link:../core
''')
        turbo = json.loads((ROOT / 'turbo.json').read_text())
        self.write('turbo.json', json.dumps(turbo))
        self.write('.node-version', '24.22.3\n')
        self.write('.dockerignore', 'node_modules\n')
        self.write('.github/workflows/deploy-backend.yml', 'name: backend\n')
        self.write('.github/workflows/deploy-frontend.yml', 'name: frontend\n')
        for package in ('server', 'client', 'core'):
            definition = {'name': '@fixture/' + package, 'private': True, 'scripts': {'build': 'echo build'}}
            if package != 'core': definition['dependencies'] = {'@fixture/core': 'workspace:*'}
            self.write(package + '/package.json', json.dumps(definition))
            self.write(package + '/src/index.ts', 'export const value = 1;\n')
        self.git('init', '-q')
        self.commit('initial')
        self.base = self.git('rev-parse', 'HEAD').stdout.strip()

    def tearDown(self):
        self.directory.cleanup()

    def write(self, path, text):
        target = self.root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text)

    def git(self, *args):
        return subprocess.run(['git', *args], cwd=self.root, check=True, capture_output=True, text=True)

    def commit(self, message):
        self.git('add', '.')
        self.git('-c', 'user.name=Fixture', '-c', 'user.email=fixture@example.com', '-c', 'commit.gpgsign=false', 'commit', '-qm', message)

    def affected(self, package):
        result = subprocess.run([str(TURBO), 'query', 'affected', '--tasks', 'build',
            '--packages', '@fixture/' + package, '--base', self.base, '--head', 'HEAD', '--exit-code'],
            cwd=self.root, env=self.env, capture_output=True, text=True)
        self.assertIn(result.returncode, (0, 1), result.stderr)
        return result.returncode == 1

    def test_clean_and_docs_only_do_not_rebuild_apps(self):
        self.assertFalse(self.affected('server'))
        self.assertFalse(self.affected('client'))
        self.write('README.md', 'Documentation only\n')
        self.commit('docs')
        self.assertFalse(self.affected('server'))
        self.assertFalse(self.affected('client'))

    def test_frontend_change_does_not_select_backend(self):
        self.write('client/src/index.ts', 'export const value = 2;\n')
        self.commit('frontend')
        self.assertFalse(self.affected('server'))
        self.assertTrue(self.affected('client'))

    def test_shared_package_selects_both(self):
        self.write('core/src/index.ts', 'export const value = 2;\n')
        self.commit('shared')
        self.assertTrue(self.affected('server'))
        self.assertTrue(self.affected('client'))

    def test_server_auth_type_inputs_also_select_frontend(self):
        self.write('server/src/index.ts', 'export const value = 2;\n')
        self.commit('backend auth types')
        self.assertTrue(self.affected('server'))
        self.assertTrue(self.affected('client'))

    def test_deployment_procedure_is_an_explicit_global_input(self):
        self.write('.github/workflows/deploy-backend.yml', 'name: changed backend\n')
        self.commit('deployment procedure')
        self.assertTrue(self.affected('server'))
        self.assertTrue(self.affected('client'))


if __name__ == '__main__':
    unittest.main()
