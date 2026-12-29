# Workflow scripts and their tests

Folders identify the workflow that owns the logic. `shared-deployment` and
`terraform` contain helpers used by more than one workflow. Tests sit beside
their owner, including tests for code that remains embedded in workflow YAML.

**All tests below run in `infrastructure-checks.yml` → `validate` job.**
That workflow executes the tests; it does not own all the behavior they protect.
Tests use fixtures and temporary local files/Git repositories, not AWS access.

## Complete structure

```text
scripts/
├── README.md
├── .gitignore
├── delivery-testing/
│   ├── find_deployment_baselines.cjs
│   ├── deployment_changes.py
│   └── tests/
│       ├── deployment_baselines.test.cjs
│       ├── delivery_workflow.test.cjs
│       ├── test_deployment_changes.py
│       ├── test_delivery_results.py
│       └── test_turbo_affected.py
├── shared-deployment/
│   ├── deployment_config.py
│   ├── record_deployment.py
│   └── tests/
│       ├── test_deployment_config.py
│       └── test_record_deployment.py
├── terraform/
│   ├── check_terraform_apply_plan.py
│   └── tests/
│       ├── test_check_terraform_apply_plan.py
│       ├── test_plan_workflow.py
│       └── test_apply_workflow.py
├── migration-guard/
│   └── tests/
│       └── test_migration_workflow.py
└── test-support/
    ├── deployment_fixture.py
    └── workflow_steps.py
```

No backend-only or frontend-only script currently needs its own folder. Both
deployment workflows use the same recording helper. Do not duplicate a shared
helper just to give each workflow its own copy.

## Workflow → job → helper → tests

Paths in this table are relative to `scripts/`.

| Workflow / job | Helper and responsibility | Tests |
|---|---|---|
| `delivery-testing.yml` / `infrastructure` | `shared-deployment/deployment_config.py`: validate the selected Terraform output and export `config` | `shared-deployment/tests/test_deployment_config.py` |
| `delivery-testing.yml` / `changes` | `delivery-testing/find_deployment_baselines.cjs`: find each app's last verified deployment record in GitHub artifacts | `delivery-testing/tests/deployment_baselines.test.cjs` |
| `delivery-testing.yml` / `changes` | `delivery-testing/deployment_changes.py`: compare selected configuration and ask Turbo which builds are affected | `delivery-testing/tests/test_deployment_changes.py`, `test_turbo_affected.py` in the same folder |
| `deploy-backend.yml` / `record`; `deploy-frontend.yml` / `record` | `shared-deployment/record_deployment.py`: write source/config/build metadata after verification succeeds | `shared-deployment/tests/test_record_deployment.py` |
| `terraform-plan.yml` / `plan`; `terraform-apply.yml` / `apply` | `terraform/check_terraform_apply_plan.py`: reject protected or out-of-scope IAM administration | `terraform/tests/test_check_terraform_apply_plan.py` |

Some logic intentionally remains inside YAML. Its tests have explicit workflow
names and live under that workflow's owner:

| Workflow / job | Embedded behavior protected | Tests |
|---|---|---|
| `delivery-testing.yml` / job definitions | Workflow calls, dependencies, skip/failure conditions and delivery modes | `delivery-testing/tests/delivery_workflow.test.cjs` |
| `delivery-testing.yml` / `result` | Final success/failure decisions and summary command | `delivery-testing/tests/test_delivery_results.py` |
| `terraform-plan.yml` / `plan` | Terraform exit-code handling and exact private saved-plan upload identity | `terraform/tests/test_plan_workflow.py` |
| `terraform-apply.yml` / `apply` | Exact downloaded plan version, checksum and source verification | `terraform/tests/test_apply_workflow.py` |
| `migration-guard.yml` / `check-immutable-migrations` | Migration comparisons for PR, push and manual runs | `migration-guard/tests/test_migration_workflow.py` |

## Shared dependencies

```text
delivery-testing/deployment_changes.py
    └── shared-deployment/deployment_config.py
          ├── validate(): check selected settings
          └── fingerprint(): calculate the settings comparison value

shared-deployment/record_deployment.py
    └── shared-deployment/deployment_config.py
          └── The same validation and fingerprint functions
```

The change detector and record writer must use the same fingerprint calculation.
It belongs in shared configuration code; a shared record writer must not import
a coordinator-owned change detector. The scripts keep the existing command-line
entry points; the change detector explicitly locates the sibling shared folder
so it can run from the repository root or another working directory.

`test-support/deployment_fixture.py` provides example selected settings to tests.
`test-support/workflow_steps.py` reads actual named `run` blocks from YAML for
offline command tests. Neither support file is executed by deployment jobs.
Tests replace AWS/Terraform commands where necessary and never print real state
or raw plan contents.

## Run all suites locally

From the repository root, with the project's Node/pnpm dependencies installed:

```sh
set -e
for tests in .github/scripts/*/tests; do
  python3 -m unittest discover -s "$tests" -p 'test_*.py'
done
node --test .github/scripts/*/tests/*.test.cjs
```

The infrastructure-checks workflow uses this same discovery pattern. Each
owner's Python tests are discovered separately; Node receives all `*.test.cjs`
files under owner test folders. `test-support` is not a test suite.
