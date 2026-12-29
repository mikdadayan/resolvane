"""Compare each component against its last successful testing deployment."""

import json
import os
from pathlib import Path
import re
import subprocess
import sys

# Shared with the backend/frontend record steps; these are standalone CLI scripts.
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "shared-deployment"))
from deployment_config import validate, fingerprint


PACKAGES = {'backend': '@resolvane/server', 'frontend': '@resolvane/client'}


def affected(component, baseline, config, head, run):
    if (not baseline or baseline.get('component') != component or baseline.get('environment') != 'testing'
            or not re.fullmatch('[a-f0-9]{40}', str(baseline.get('sha', '')))):
        return True
    if baseline.get('config_sha256') != fingerprint(component, config):
        return True
    base = baseline['sha']
    if run(['git', 'merge-base', '--is-ancestor', base, head]).returncode != 0:
        return True
    result = run(['pnpm', 'exec', 'turbo', 'query', 'affected', '--tasks', 'build',
                  '--packages', PACKAGES[component], '--base', base, '--head', head, '--exit-code'])
    # Turbo uses 0 = unaffected, 1 = affected, 2 = error. Do not confuse this
    # with Terraform's different detailed-exitcode meanings.
    if result.returncode not in (0, 1):
        raise ValueError(f'Turborepo could not determine the affected {component} build.')
    return result.returncode == 1


def main():
    config = validate(json.loads(os.environ['DEPLOYMENT_CONFIG']))
    head = os.environ['GITHUB_SHA']
    def run(args):
        return subprocess.run(args, capture_output=True, text=True, check=False)
    with open(os.environ['GITHUB_OUTPUT'], 'a') as target:
        for component in PACKAGES:
            path = Path(os.environ['RUNNER_TEMP']) / f'baseline-{component}' / 'deployment.json'
            try:
                baseline = json.loads(path.read_text())
            except (FileNotFoundError, ValueError):
                baseline = None
            changed = affected(component, baseline, config, head, run)
            target.write(f'{component}_changed={str(changed).lower()}\n')
            print(f'{component}: deploy={str(changed).lower()} (compared with successful component deployment)')


if __name__ == '__main__':
    main()
