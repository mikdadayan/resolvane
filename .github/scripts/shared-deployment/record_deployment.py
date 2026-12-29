"""Write metadata only after a component's deployment and verification succeed."""
import json
import os
import re
from pathlib import Path
from deployment_config import validate, fingerprint

component = os.environ['COMPONENT']
if component not in ('backend', 'frontend'):
    raise SystemExit('Unknown component')
config = validate(json.loads(os.environ['DEPLOYMENT_CONFIG']))
if not re.fullmatch('[a-f0-9]{40}', os.environ['DEPLOYED_SHA']):
    raise SystemExit('Invalid deployed source commit')
artifact = os.environ.get('ARTIFACT')
if component == 'backend' and (not artifact or not re.fullmatch(re.escape(config['backend_repository_url']) + r'@sha256:[a-f0-9]{64}', artifact)):
    raise SystemExit('Missing or invalid deployed image digest')
if component == 'frontend' and (not artifact or not re.fullmatch(r'github-artifact:[1-9][0-9]*', artifact)):
    raise SystemExit('Missing frontend build artifact identifier')
path = Path(os.environ['RUNNER_TEMP']) / f'deployed-{component}'
path.mkdir(exist_ok=True)
(path / 'deployment.json').write_text(json.dumps({
    'component': component,
    'environment': 'testing',
    'sha': os.environ['DEPLOYED_SHA'],
    'artifact': artifact,
    'config_sha256': fingerprint(component, config),
}, indent=2) + '\n')
