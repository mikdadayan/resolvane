const test = require('node:test');
const assert = require('node:assert/strict');
const baselines = require('../find_deployment_baselines.cjs');

test('baseline selects verified component marker even if later sibling deployment failed', async () => {
  const outputs = {};
  const run = { workflow_id: 8, status: 'completed', conclusion: 'failure', head_branch: 'master',
    head_repository: { id: 7 }, event: 'push' };
  const h = {
    context: { repo: {}, runId: 10, payload: { repository: { id: 7 } } },
    core: { setOutput: (k, v) => outputs[k] = v },
    github: { paginate: async (_fn, args) => args.name.includes('backend') ? [
      { id: 40, expired: true, workflow_run: { id: 3 } },
      { id: 30, expired: false, workflow_run: { id: 10 } },
      { id: 20, expired: false, workflow_run: { id: 2 } },
    ] : [], rest: { actions: {
      listArtifactsForRepo() {}, getWorkflowRun: async () => ({ data: run }),
      getWorkflow: async () => ({ data: { path: '.github/workflows/delivery-testing.yml' } }),
    } } },
  };
  await baselines(h);
  assert.equal(outputs.backend_artifact_id, '20'); assert.equal(outputs.frontend_artifact_id, '');
  run.head_branch = 'feature'; await baselines(h); assert.equal(outputs.backend_artifact_id, '');
  run.head_branch = 'master'; run.head_repository.id = 99;
  await baselines(h); assert.equal(outputs.backend_artifact_id, '');
});
