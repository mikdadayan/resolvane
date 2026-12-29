const test = require('node:test');
const assert = require('node:assert/strict');

// Evaluate the actual YAML job conditions against failure/skip scenarios.
// This reads only our simple folded `if` expression, not arbitrary YAML.
const fs = require('node:fs');
const path = require('node:path');
function condition(file, job) {
  const text = fs.readFileSync(path.join(__dirname, '../../../workflows', file), 'utf8');
  const start = text.indexOf(`\n  ${job}:\n`);
  assert.notEqual(start, -1);
  const block = text.slice(start + 1).split(/\n  [a-zA-Z][a-zA-Z0-9_-]*:\n/)[0];
  const match = block.match(/\n    if: >-\n((?:      [^\n]*\n)+)/);
  assert.ok(match, `Missing folded condition for ${job}`);
  const expression = match[1].trim().replace(/needs\.([a-zA-Z0-9_-]+)/g, "needs['$1']");
  return (needs, inputs = {}, cancelled = false) => Function('needs', 'inputs', 'cancelled', `return (${expression})`)(needs, inputs, () => cancelled);
}
function outcome(result, outputs = {}) { return { result, outputs }; }
test('actual readiness condition accepts deliberate no-change skip only', () => {
  const ready = condition('delivery-testing.yml', 'infrastructure');
  assert.equal(ready({ plan: outcome('success', { has_changes: 'false' }), apply: outcome('skipped') }), true);
  assert.equal(ready({ plan: outcome('success', { has_changes: 'true' }), apply: outcome('success') }), true);
  for (const apply of ['failure', 'cancelled', 'skipped']) {
    assert.equal(ready({ plan: outcome('success', { has_changes: 'true' }), apply: outcome(apply) }), false);
  }
  assert.equal(ready({ plan: outcome('failure'), apply: outcome('skipped') }), false);
});
test('actual frontend gate accepts backend-only skip but blocks required backend failure/skip', () => {
  const ready = condition('delivery-testing.yml', 'deploy-frontend');
  const needs = { infrastructure: outcome('success'), changes: outcome('success', { backend_changed: 'false', frontend_changed: 'true' }),
    'deploy-backend': outcome('skipped') };
  assert.equal(ready(needs), true);
  needs.changes.outputs.backend_changed = 'true'; assert.equal(ready(needs), false);
  needs['deploy-backend'] = outcome('failure'); assert.equal(ready(needs), false);
  needs['deploy-backend'] = outcome('success'); assert.equal(ready(needs), true);
  needs.changes.outputs.frontend_changed = 'false'; assert.equal(ready(needs), false);
  assert.equal(ready(needs, {}, true), false);
});

test('there is one delivery entry point and both component workflows have matching responsibilities', () => {
  const root = path.join(__dirname, '../../../workflows');
  const files = fs.readdirSync(root).filter(p => p.endsWith('.yml'));
  assert.deepEqual(files.sort(), ['application-checks.yml', 'delivery-testing.yml', 'deploy-backend.yml',
    'deploy-frontend.yml', 'infrastructure-checks.yml', 'migration-guard.yml', 'terraform-apply.yml', 'terraform-plan.yml']);
  const entry = fs.readFileSync(path.join(root, 'delivery-testing.yml'), 'utf8');
  assert.match(entry, /  plan:\n    needs: \[application-checks, migration-checks, infrastructure-checks\]/);
  assert.doesNotMatch(entry, /require_ci|check_testing_resources/);
  assert.match(entry, /  workflow_dispatch:/);
  for (const file of ['deploy-backend.yml', 'deploy-frontend.yml']) {
    const text = fs.readFileSync(path.join(root, file), 'utf8');
    assert.match(text, /  workflow_call:/); assert.doesNotMatch(text, /workflow_dispatch|coordinated:/);
    assert.deepEqual([...text.matchAll(/^  ([a-z-]+):$/gm)].map(m => m[1]).filter(k => ['build', 'deploy', 'verify', 'record'].includes(k)),
      ['build', 'deploy', 'verify', 'record']);
    assert.match(text, /  record:\n    needs: \[build, verify\]/);
  }
  for (const file of ['terraform-plan.yml', 'terraform-apply.yml']) {
    const text = fs.readFileSync(path.join(root, file), 'utf8');
    assert.match(text, /workflow_call:/); assert.doesNotMatch(text, /workflow_dispatch|coordinated:/);
  }
});


test('infrastructure-only skips application settings and deployment prerequisites', () => {
  const ready = condition('delivery-testing.yml', 'infrastructure');
  const needs = { plan: outcome('success', { has_changes: 'false' }), apply: outcome('skipped') };
  assert.equal(ready(needs, { mode: 'infrastructure-only' }), false);
  assert.equal(ready(needs, { mode: 'delivery' }), true);
  assert.equal(ready(needs), true); // Push events do not have manual inputs.
});

test('check workflows are called directly on master and cannot cancel their siblings', () => {
  const root = path.join(__dirname, '../../../workflows');
  const groups = new Set();
  for (const file of ['application-checks.yml', 'migration-guard.yml', 'infrastructure-checks.yml']) {
    const text = fs.readFileSync(path.join(root, file), 'utf8');
    assert.match(text, /  workflow_call:/); assert.match(text, /  pull_request:/);
    assert.doesNotMatch(text, /  push:|github\.workflow/);
    const group = text.match(/  group: ([^\n]+)/)[1];
    assert.ok(!groups.has(group)); groups.add(group);
  }
});
