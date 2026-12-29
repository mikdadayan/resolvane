"""Read actual workflow command blocks for offline tests across workflow owners."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]


def workflow_run_step(file, name):
    text = (ROOT / '.github' / 'workflows' / file).read_text()
    block = text.split(f'      - name: {name}\n', 1)[1].split('\n      - ', 1)[0]
    run = block.split('        run: |\n', 1)[1]
    return '\n'.join(line[10:] if line.startswith('          ') else line for line in run.splitlines()) + '\n'
