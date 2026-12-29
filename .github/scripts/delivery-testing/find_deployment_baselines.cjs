// Public artifacts contain only source/configuration fingerprints, never state.
module.exports = async ({ github, context, core }) => {
  for (const component of ['backend', 'frontend']) {
    const artifacts = await github.paginate(github.rest.actions.listArtifactsForRepo, {
      ...context.repo, name: `testing-${component}-source`, per_page: 100,
    });
    let selected;
    for (const artifact of artifacts.filter(a => !a.expired).sort((a, b) => b.id - a.id)) {
      const id = artifact.workflow_run?.id;
      if (!id || id === context.runId) continue;
      const { data: run } = await github.rest.actions.getWorkflowRun({ ...context.repo, run_id: id });
      if (run.status !== 'completed' || run.head_branch !== 'master'
          || !['push', 'workflow_dispatch'].includes(run.event)
          || run.head_repository?.id !== context.payload.repository.id) continue;
      const { data: workflow } = await github.rest.actions.getWorkflow({ ...context.repo, workflow_id: run.workflow_id });
      if (workflow.path !== '.github/workflows/delivery-testing.yml') continue;
      selected = artifact;
      break;
    }
    core.setOutput(`${component}_artifact_id`, selected ? String(selected.id) : '');
    core.setOutput(`${component}_run_id`, selected ? String(selected.workflow_run.id) : '');
  }
};
