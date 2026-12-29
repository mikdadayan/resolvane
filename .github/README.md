# Testing pipeline

**One entry point:** `delivery-testing.yml`, started by a push/merge to `master`
or manually with **Actions → Deliver testing → Run workflow → master**.
Choose `delivery` (the default) or `infrastructure-only`. Infrastructure-only runs
the same checks and Plan/conditional approved Apply, then stops before app jobs.
The other delivery workflows are callable procedures, not separate buttons.
`testing` means the AWS environment; automated tests are the check workflows.

## Exact workflow structure

```text
delivery-testing.yml
    ├── Calls checks directly for its exact commit
    │     ├── application-checks.yml
    │     ├── migration-guard.yml
    │     └── infrastructure-checks.yml
    ├── terraform-plan.yml
    ├── terraform-apply.yml, only when Plan finds changes
    ├── Reads and validates selected Terraform deployment outputs
    ├── Determines which applications changed since their verified deployment
    ├── deploy-backend.yml, if affected
    │     └── build → deploy → verify → record
    └── deploy-frontend.yml, if affected
          └── build → deploy → verify → record
```

| File | Responsibility | Trigger |
|---|---|---|
| `delivery-testing.yml` | Owns order, conditional decisions, settings handoff and final result | Master push or manual |
| `terraform-plan.yml` | Full refreshed plan, IAM scope check and private saved-plan upload | Called by coordinator |
| `terraform-apply.yml` | Approval, exact saved-plan verification and execution | Called by coordinator when needed |
| `deploy-backend.yml` | Build/push one immutable image; migrate, update ECS, verify health, record success | Called when backend is affected |
| `deploy-frontend.yml` | Build files; upload to S3, verify HTTP/browser behavior, record success | Called when frontend is affected |
| `application-checks.yml` | Existing application lint, unit/integration/browser tests, types and builds | PR or called by coordinator |
| `migration-guard.yml` | Reject modification/deletion of committed migrations | PR or called by coordinator |
| `infrastructure-checks.yml` | Terraform formatting/backend-free validation and offline pipeline-helper tests | PR or called by coordinator |

The application-checks file was renamed from client-quality-checks because it
covers both applications. Review repository rules that explicitly reference the
old workflow file; application check job names are unchanged. PR approval alone
never starts a deployment. PR checks receive no AWS credentials or private state.

There are no separate prepare, build or release entry-point workflows. Backend
and frontend have matching job responsibilities. Production promotion, semantic
release publication and versioned rollback are separate future features, not
alternate modes inside this testing pipeline. Previously published releases are
not deleted; the old procedures remain recoverable in Git history.

## Dependencies and identity

A delivery uses one exact master SHA, including every checkout/build. The three
check workflows are direct reusable-workflow jobs; Plan depends on them through
`needs`. CI failures stop it. There is no polling of separate workflow runs.
On PRs those same checks run independently, without starting delivery.
The full Terraform plan runs even for app-only commits to inspect managed drift.
Exit 0 means no differences, 2 means differences, anything else is failure.
No-change plans skip Apply. All differences, including output-only changes, need
`terraform-testing-apply` environment approval. Failed/cancelled Apply blocks apps.

The Plan role reads AWS/state, manages the lock and uploads private plans. The
Apply role changes permitted infrastructure and writes shared state. Deployment
roles build/publish/update applications. ECS execution permissions remain separate.
No SSO, role trust or permission policies are changed by this implementation.
Bootstrap/state-storage administration stays outside this pipeline.

Plan and Apply are jobs in the same workflow run: they share GitHub's run ID,
attempt and commit. They no longer look up a separately dispatched Plan run.
Plan passes S3 VersionId and SHA256 through workflow outputs. Apply constructs
`plans/testing/<run-id>/<attempt>/<sha>/testing.tfplan`, downloads that exact
version and verifies length, local/S3 checksum and stored source/run metadata.
The existing IAM plan guard runs before upload and again on the downloaded plan.
No binary plan, state or raw Terraform JSON is published to GitHub artifacts.

Parent concurrency `testing-delivery` serializes complete deliveries. Called
Terraform procedures use `terraform-testing-state` so they cannot deadlock with
the parent. Native S3 locks protect other Terraform clients. Stale saved plans
are rejected. Neither lock prevents console changes; drift outside declared or
managed settings may be invisible. A console edit after planning may not change
the state serial. No automatic drift repair, retry or transactional rollback exists.
GitHub retains one running and one pending delivery, not a durable FIFO queue.

## Settings and affected applications

The coordinator's infrastructure job reads **only** the allowlisted Terraform
`deployment` output and validates its schema. The preceding refreshed Terraform
plan already reads managed resources from AWS; a second broad inventory checker
is unnecessary. The coordinator passes this selected non-secret configuration
to the application workflows. No Parameter Store resources or full state exports.
AWS role/region/private plan-bucket variables bootstrap access; testing smoke
credentials remain GitHub environment secrets.

Each app compares code and selected deployment configuration against its own
last successful deployment. `turbo query affected --tasks build` uses the existing
workspace dependency graph and declared build inputs, with each app’s deployed
SHA as its base. Shared dependency changes propagate to consumers. The build
inputs also include server auth types/schema and deployment workflow files.
Configuration fingerprints cover selected Terraform outputs. Missing, expired
or non-ancestor deployment history causes a rebuild. API errors block rather than
silently skipping work. Configuration changes can require an app deployment even
without changed source files.

`testing-backend-source` and `testing-frontend-source` are 90-day artifacts with
only component/environment, source SHA, build identifier and a fingerprint of
selected non-secret configuration. The backend identifier is an image digest;
frontend is its GitHub build artifact ID (build retention 30 days). Each `record`
job runs only after `verify` succeeds, so backend success is retained even if the
later frontend fails. These are deployment-history records, not Terraform state.

Backend and frontend execute sequentially when both are affected. An intentionally
unaffected backend can be skipped; a failed required backend blocks frontend.
Frontend also checks backend health before uploads. Both use existing runtime
secrets, migration procedure, upload ordering, no-store caching and smoke tests.
A successful Plan and valid settings do not prove runtime IAM/network/database
health or identify an undeclared new requirement; deployed tests still matter.
Add compatible infrastructure first; remove obsolete resources in a later
reviewed change after old applications stop depending on them.

## Small helper responsibilities

| Script | Purpose |
|---|---|
| `terraform/check_terraform_apply_plan.py` | Existing protection shared by Plan/Apply against out-of-scope IAM changes |
| `shared-deployment/deployment_config.py` | Validate/export selected settings and calculate their comparison fingerprint |
| `delivery-testing/find_deployment_baselines.cjs` | Find verified component history from this coordinator |
| `delivery-testing/deployment_changes.py` | Ask Turbo which builds are affected and compare selected config with each deployed baseline |
| `shared-deployment/record_deployment.py` | Write metadata after verified backend/frontend deployment |

Paths are relative to `scripts/`. Tests sit beside their workflow owner; shared
test fixtures live in `scripts/test-support/`. See the [complete script and test
map](scripts/README.md) for every workflow → job → script → test connection,
including tests for commands embedded in YAML. All suites run in
`infrastructure-checks.yml` → `validate`.

No helper chooses deployment order or starts another workflow; that order is
visible in the coordinator's `needs` and `if` declarations.

## Local checks and first rollout

```sh
terraform fmt -check -recursive infra
terraform -chdir=infra/environments/testing validate -no-color
# Install workspace dependencies first; Turbo fixture tests use the pinned binary.
set -e
for tests in .github/scripts/*/tests; do
  python3 -m unittest discover -s "$tests" -p 'test_*.py'
done
node --test .github/scripts/*/tests/*.test.cjs
# If installed:
actionlint -shellcheck= -pyflakes=
```

The user authorized a local commit on ci/testing-delivery-pipeline. Pushing,
merging and hosted execution require their next instruction. Merging activates
the pipeline. First rollout adds the selected Terraform output and removes the session-
specific caller_arn diagnostic; expect an approved output/state update. It does
not introduce resource changes by itself. No component history exists initially,
so both applications deliberately deploy. Existing AWS variables and dedicated
smoke credentials must be available. Local checks do not verify hosted OIDC or
actual deployments. On failure inspect logs/state and start a fresh delivery;
do not blindly rerun an old Apply job with a different run attempt.
