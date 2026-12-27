# Terraform agent context

Read the root `CLAUDE.md` and `infra/README.md` before changing Terraform. Preserve
existing AWS settings during adoption; improvements require separately reviewed
changes. The user is learning: explain each new file, keyword, reference, command
and authorization change in small steps. Discuss scope before implementing.
The user runs AWS inspections, Terraform plans and reviewed saved-plan applies;
agents edit local files and run local checks. Do not apply infrastructure for them.

## Current checkpoint — 2026-12-28

IAM commit 0b4d4ec was merged into master 54618e6. Fresh plan run 52160710082
(job 161292728822) succeeded through private S3 upload; agent inspected the
steps/logs. It proposed only caller_arn output change, no AWS resource changes.
This completes the commit/merge/manual-plan checkpoint below. Current branch
ci/testing-terraform-apply was created from freshly fetched master 54618e6.

The separate manual apply workflow is now implemented LOCALLY at
.github/workflows/terraform-apply.yml, prepared for commit and not verified live.
It accepts a successful manual master plan run ID, exact S3 VersionId and base64
SHA256 from that run's summary. The metadata-only review-plan job has no GitHub
environment or AWS credentials. It checks repository, workflow, successful run,
attempt and exact dispatch SHA, then derives the private S3 key. The protected
apply job needs review-plan and uses environment terraform-testing-apply; its
reviewer rules must pass before the runner starts or receives AWS credentials.
Both workflows share terraform-testing-state concurrency without cancellation.

After approval, apply rechecks live master, checks out the selected SHA without
persisted Git credentials, assumes the existing apply role through OIDC, and
downloads the exact S3 key AND VersionId with expected account/owner and checksum
mode enabled. It validates nonempty/full length, version, local and S3 checksums,
and commit/run/attempt metadata. Binary and response metadata stay on the runner;
only identifiers/checksum/action counts are summarized. Version uses equals
syntax to safely handle opaque IDs starting with a dash.

Terraform 1.17.1 setup, init -input=false -lockfile=readonly -no-color and validate
follow verification. The helper .github/scripts/check_terraform_apply_plan.py
privately consumes terraform show -json through a pipe, without printing plan
values. It rejects IAM changes outside declared bounded application roles,
including CI identities, customer managed policies and OIDC administration. Such
changes require the local setup identity. Unknown role targets fail closed.
This is an early scope check, not a replacement for AWS permission evaluation.

After another live master check, the job runs exactly:
terraform apply -input=false -no-color -lock-timeout=5m testing.tfplan
It does not generate a replacement plan or migrate state. Terraform locks shared
state and rejects a plan whose recorded state has become stale. Failure may leave
partial changes: inspect logs/state before creating a fresh plan; no automatic
retry or application rollout. Saved-plan mode does not prompt for approval again;
GitHub environment approval is the human gate.

Local checks: YAML/static invariants, 17 mocked selection cases, 12 stubbed download
fixtures (including corruption), 3 master-check fixtures and 14 IAM guard tests.
Run helper tests with python3 -m unittest discover -s .github/scripts/tests -p
"test_*.py". Python caches are ignored. No live workflow/OIDC/S3/apply execution
or actionlint run yet. Environment variables AWS_TERRAFORM_APPLY_ROLE_ARN,
AWS_REGION and AWS_TERRAFORM_PLAN_BUCKET must be set in terraform-testing-apply;
testing environment variables do not carry over. The user confirmed these three
variables and protection rules: required reviewer mikdadayan, self-review allowed,
administrator bypass disabled, and master-only deployments. This is user-reported,
not independent API inspection. After review/commit/merge, generate
a fresh plan for the same master SHA before testing this workflow. Do not reuse
old setup plans or dispatch an apply on the user's behalf.

All planned testing Terraform apply permission groups have been applied locally
by the user, followed by a reported No changes plan. The final group was
ResolvaneTestingTerraformApplicationIAM and its role attachment. The original
adoption count was 70, the plan-role additions brought it to 74, and the apply
identity adds 17 managed resources: expected testing count 91. These counts are
inferred from reviewed plans/user confirmations, not an independent remote-state
or complete-account inventory audit. Bootstrap has six separately managed resources.
No imports, state moves, migrations or applied saved plans should be repeated.

The earlier IAM branch infra/testing-terraform-apply-permissions was merged before
this workflow work. Current branch is ci/testing-terraform-apply, based on master
54618e6. The user authorized committing the workflow after confirming environment
settings. Do not push or merge without authorization. Backend/frontend releases
are unnecessary. After merge, generate a fresh matching plan; do not reuse setup
plans. The user starts and approves the live apply.

## State, tooling and verified plan workflow

- Testing and bootstrap both use the existing private S3 state bucket, distinct
  testing/terraform.tfstate and bootstrap/terraform.tfstate keys and native .tflock
  objects. Both migrations are complete. Remote state is authoritative; local
  .terraform/terraform.tfstate is backend metadata, not active infrastructure state.
- Terraform 1.17.1; AWS provider 6.74.0 (~>6.0). Keep these versions and CI's
  -lockfile=readonly. The Mac/Linux checksum fix is already merged and verified.
- Manual plan run 51991923936, job 160751936612, master 673aa8a, succeeded on
  2026-12-26: OIDC, backend init, validation, plan and private S3 upload. Only
  caller_arn output changed; no AWS resource changes were proposed or applied.
- .github/workflows/terraform-plan.yml is workflow_dispatch only, master-only,
  environment testing, concurrency terraform-testing-state. It never applies.
- Private plan key: plans/testing/<run-id>/<attempt>/<commit>/testing.tfplan.
  Summary records bucket/key/exact VersionId/SHA256 checksum/source commit. Upload
  uses expected owner, SSE-S3, checksum and If-None-Match, and fails without a
  VersionId. Binary plans/state must not become public GitHub artifacts: repo is
  public. Future apply must verify exact version/checksum/commit, not latest object.

## Apply identity and permission scope

The role github-resolvane-testing-terraform-apply exists. Its OIDC trust reuses
GitHub's provider and the exact repository-ID-qualified subject ending
:environment:terraform-testing-apply. This is a SEPARATE GitHub environment from
plan/application testing. An environment subject is not a workflow-file identity.
The user configured the environment and acknowledged required reviewer self,
Prevent self-review unchecked, admin bypass disabled and master-only branches.
Only the earlier screenshot was independently seen (it initially had bypass/no
branch restriction); recheck final protections before enabling the apply job.
A manually started workflow and required-reviewer job approval are distinct.

The apply role attaches AWS ReadOnlyAccess (account-wide reads, including other
state objects; do not claim read isolation). Five inline policy groups:

| File suffix after github_terraform_apply_ | Scope |
|---|---|
| policies.tf | ReadOnlyAccess attachment and exact testing state Get/Put, lock Get/Put/Delete |
| network_policy.tf | 37 explicit networking actions; nine network resource types across account/eu-north-1, not only our VPC; no instance APIs |
| application_policy.tf | Named ECS cluster/service/task-family registration/tags; PassRole only existing execution role to ecs-tasks.amazonaws.com |
| load_balancing_policy.tf | Named ALB/listeners/target group, generated-suffix wildcards, eu-north-1 |
| database_policy.tf | Named DB/subnet-group CRUD/tags, referenced default groups, exact-key CreateGrant only via RDS and GrantIsForAWSResource |

Five customer-managed policies plus attachments (files in modules/iam):

| File suffix | Policy name after ResolvaneTestingTerraform |
|---|---|
| frontend_storage_policy.tf | FrontendStorage: exact frontend S3 bucket configuration, no object-upload/delete APIs |
| cloudfront_policy.tf | CloudFront: shared frontend delivery AND backend routing, OAC and SPA function |
| waf_policy.tf | WAF: named global ACL pattern, us-east-1 only |
| supporting_policy.tf | Supporting: named ECR configuration, backend log group and named secret configuration |
| application_iam_policy.tf | ApplicationIAM: bounded application roles; explicit CI/boundary protections |

No AWS AdministratorAccess. Existing module outputs pass ARNs/names through the
testing root to IAM inputs; no manual resource-ID duplication is required there.
cloudfront_* IAM inputs reflect shared distribution ownership; the existing app
release invalidation policy's rendered permissions are unchanged by that rename.
CloudFront resources remain in the existing frontend module: no module/state
restructure or actual routing/caching/function-code change was made.

Important scope/ownership limits:
- Network permission scope covers matching types throughout the account/Region;
  imported tags are inconsistent. Do not describe this as per-VPC isolation.
- CloudFront creation APIs require Resource=*; distribution creation requires its
  existing Name request tag, while function/OAC creation cannot be name-limited.
  Existing-resource updates/deletions remain scoped. Grants do not automatically
  cover every new generated resource ID or greenfield deployment requirement.
- DeregisterTaskDefinition requires unscoped access and is intentionally omitted;
  imported task baseline has prevent_destroy. Releases own deployed revisions;
  ECS owns runtime target registrations. Review lifecycle/permissions together
  before changing the baseline. Existing ECS/ELB service-linked roles are assumed.
- Secrets Manager UpdateSecret/CreateSecret can write values even though Terraform
  declares metadata only. Do not call that grant a field-level metadata boundary.
  No actual secret values are read/stored and no secret-value read API was added.
- No KMS key administration or default DB group administration. Existing key
  policy must also authorize RDS; it was not changed. DB password provisioning,
  final snapshot/update timing and other import exceptions remain unresolved for
  fresh/production deployment. IAM permissions alone do not fix those issues.
- Measured inline aggregate 6411 characters (<10240); managed documents measured
  FrontendStorage 473, CloudFront 1501, WAF 376, Supporting 1316, ApplicationIAM
  2233 (<6144 each), using testing identifiers in isolated Terraform expressions.
  AWS service authorization metadata checked action names/resource/condition
  support; no live IAM simulation or application rollout verified these grants.

## Application boundary and administrative ownership

ResolvaneApplicationRoleBoundary is an existing externally administered policy.
The user inspected v1: ECR token (*), backend image pulls, backend log writes and
one backend secret read. It is not the apply role's boundary. The user confirmed
it attached to ECRresolvane-testing-task-execution via get-role readback after a
reviewed one-update Terraform apply. task_execution_role.tf now declares it.
This narrows the execution role's effective permissions; no runtime rollout was
performed. Future app services need a reviewed boundary update by an administrator.

ApplicationIAM permits CreateRole/PutRolePermissionsBoundary only with this cap
on the exact execution role and role/resolvane/*. Policy/trust/update/delete
operations require iam:PermissionsBoundary equality. Tag/UntagRole are separately
scoped because that condition is unsupported there. Boundary deletion/replacement
is explicitly denied. Deny NotAction iam:Get*/iam:List* protects existing GitHub
roles, OIDC provider, boundary and policy/ResolvaneTestingTerraform*. The apply
identity cannot administer its own CI role/policies. Existing PassRole remains
only the execution role; new app role handoffs require separate review. No IAM
user/group, service-linked-role or standalone application-policy CRUD is granted.

Local resolvane-role-setup selects the ResolvaneTerraformBootstrap Identity Center
permission set and resolvane-mik session. Existing resolvane-infrastructure and
resolvane-readonly are separate purposes; do not broaden their permissions.
The original shared resolvane SSO session was another user, so do not accidentally
reuse it when the setup assignment belongs to the intended setup identity.
Setup permission-set changes were manual (not Terraform-managed). Its ReadOnlyAccess
plus inline grants allow named CI role management, exact state/lock writes,
ReadOnlyAccess attachments, CRUD/version/tag administration of the five EXACT
managed policies above and attachment only to apply, plus setting only the
existing boundary on the exact execution role. No full AdministratorAccess.
Prepared JSON: /tmp/resolvane-terraform-bootstrap-managed-policy-setup.json; temp
files may disappear. Console provisioning was user-reported, not independently
read. The setup identity is privileged: it can change CI permissions, so do not
claim its named-role scope prevents escalation by that trusted administrator.

## Next phases

1. IAM commit/merge and fresh manual CI plan verification are complete (see current
   checkpoint). Do not repeat role/policy setup.
2. Discuss/build the separate manual apply workflow using terraform-testing-apply
   approval. Match trusted master source, exact saved plan/version/checksum and
   Terraform/provider versions; use state writes/lock, reject stale state and
   handle failure without automatic app rollout. Same concurrency group as plan.
   The complete manual workflow is prepared for commit; live verification
   remains unfinished. No apply OIDC test or infrastructure mutation by this identity has
   been verified. Do not call it production-ready.
3. Agree infrastructure/backend/frontend coordination and last successful apply/
   release baselines. Independent workflows need explicit needs/readiness gates
   for dependent changes; compatible infra first, apps next, cleanup later.
   Code-only releases must not unconditionally apply Terraform; infra-only changes
   must not blindly deploy both apps. Existing release version inputs remain.
4. Automate PR/master triggers LAST. Earlier premature auto triggers/preview trust
   were discarded at user request. Do not restore them or introduce environments
   without discussion. Deferred frontend caching must be fixed before production.

The dated reference below explains original imports and resource ownership. Its
old pending setup/migration text is historical; the current checkpoint above wins.

## Historical adoption reference (2026-12-23)

Checkpoint recorded 2026-12-23: existing testing infrastructure has been adopted,
not newly provisioned. Terraform CLI is 1.17.1; the AWS provider is locked to
6.74.0 (constraint ~> 6.0). Recheck tooling/lock files rather than silently upgrading.

1. Read this file and README.md. For actual identifiers and console/setup history,
   read ../docs/AWS-INFRASTRUCTURE-HANDOVER.md if present locally. It is ignored;
   do not add it to Git. If missing in a clone, use configuration and read-only
   inspection rather than inventing identifiers.
2. The user just confirmed No changes after importing the frontend GitHub
   deployment policy. Every declared managed resource has a local state entry.
   Do not repeat imports or restart the Terraform introduction.
   If state is missing in a new checkout, recover the authoritative state before
   planning/applying; do not interpret missing local state as missing AWS resources
   or generate a plan to recreate the existing environment.
3. Bootstrap provisioning is complete: the user applied the reviewed saved plan
   using the resolvane-infrastructure SSO profile and reported 6 added, 0 changed,
   0 destroyed. Local bootstrap state confirms all six resource entries. The bucket
   and its versioning, public-access block, default SSE-S3 AES256 encryption,
   BucketOwnerEnforced, and HTTPS client restriction were created. The user
   confirmed a fresh no-change bootstrap plan; do not reapply the old
   bootstrap.tfplan file, which was already applied.
   infra/bootstrap is a separate root with its own remote state, provider
   lock file (copied from testing), and provider account guard/Stockholm Region.
   force_destroy=false and prevent_destroy=true are Terraform destruction controls,
   not AWS access controls. Default SSE-S3 uses S3-managed keys, not a new KMS key.
   The bucket policy denies insecure client access and does not grant permissions.
   Testing now uses that bucket at testing/terraform.tfstate, with encrypt=true,
   use_lockfile=true, Stockholm, and the expected account guard. The user checked
   the empty destination, made a local backup, confirmed copying state during
   init -migrate-state, and completed a subsequent locked plan. Local initialized
   backend metadata confirms s3 and the expected key. Do not repeat migration.
   Bootstrap/backend.tf uses the same bucket with the DISTINCT
   bootstrap/terraform.tfstate key. The user checked an empty destination, made
   an ignored backup, migrated, and confirmed a post-migration No changes plan.
   Local initialized metadata confirms S3/native locking for both roots. Remote
   state is authoritative; old local infrastructure state files are recovery
   copies, not the active backend. .terraform/terraform.tfstate is backend
   metadata, not the infrastructure state. The state-storage bucket is separate
   from the frontend bucket. Terraform CI is not configured.
   The user configured resolvane-infrastructure using existing SSO session resolvane,
   account/role fields were checked, and caller identity was reported successful.
   It selects the existing infrastructure permission set, not a newly created role.
   Keep resolvane-readonly for inspection; Infrastructure successfully provisioned
   this bucket. Do not assume app-resource read-only grants include state writes
   and lock creation/deletion. Backend access needs its own scoped permissions.
   Bootstrap's state is remote and separate from testing's 70-resource state;
   both states share a bucket under independent keys and lock objects.
   Dedicated bootstrap/CI IAM access remains future work.
   Before first uploading/migrating state, confirm versioning is enabled and
   allow AWS's recommended first-enable propagation interval (currently 15 min).
   The last bootstrap state-write timestamp and conservative first-upload time
   are recorded in the private handover. Do not manage the actual state file
   with an aws_s3_object resource.
4. A backend migration needs appropriate permissions and an explicit decision
   on bootstrap-state ownership/storage. Human access now includes read-only and
   infrastructure SSO profiles. Preserve
   the local state and review the target account/location before migration. Do
   not overwrite a remote state object or discard the existing state.
   Initial testing plan with the infrastructure profile lacked iam:GetRole and
   iam:GetOpenIDConnectProvider: PowerUserAccess excludes most IAM reads. The user
   was guided to attach IAMReadOnlyAccess to ResolvaneTestingInfrastructure in
   Identity Center, then reported a successful complete plan. Do not claim the
   exact attachment was independently inspected. ReadOnlyAccess alone lacks S3
   state/lock writes. No provider/profile is hardcoded in the Terraform files.
5. Future CI uses a dedicated Terraform role; the imported GitHub role deploys
   applications and does not become the Terraform administration role.
6. Stop at each concept for the user's questions. The user runs AWS inspection,
   imports, and plans; agents edit local files and run local checks. Clearly
   distinguish what was actually run from commands handed to the user.

### Declared resources at the checkpoint

| Module | Managed resources | Scope |
|---|---:|---|
| network | 40 | VPC, six subnets, routes/associations, gateways/EIP, endpoints, SGs/rules |
| database | 2 | RDS PostgreSQL and DB subnet group |
| registry | 1 | ECR backend repository |
| iam | 8 | Execution role/permissions, GitHub OIDC, deployment role/three inline policies |
| observability | 1 | Backend CloudWatch log group |
| application | 4 | ECS cluster, capacity association, task baseline, service |
| configuration | 1 | Secrets Manager metadata only |
| load_balancing | 3 | ALB, target group, HTTP listener |
| frontend | 9 | S3/settings/policy, OAC, function, distribution |
| edge_security | 1 | CloudFront-scoped WAF web ACL |
| **Total** | **70** | Three read-only data sources are counted separately |

A no-change plan respects the documented lifecycle ignores below. It is not a
full AWS-account inventory, a security audit, or proof of production readiness.
This count is a dated checkpoint: verify it if configuration or state changes.

### Wiring to preserve

- Environment main.tf passes network outputs to RDS, ALB, and the ECS service.
- Registry repository ARN feeds the GitHub ECR policy through the environment.
- Secret metadata ARN feeds execution-role permission and ECS secret-key references;
  secret values remain outside Terraform.
- Execution-role ARN and CloudWatch group name feed the task definition.
- ALB listener forwards to the target group; the ECS service registers task IPs.
- ALB DNS feeds CloudFront's backend origin; S3's regional hostname feeds its
  frontend origin. Behaviors choose the origin; they are not separate resources.
- S3 origin references OAC. The bucket policy grants GetObject to the CloudFront
  service only when SourceArn equals this distribution's ARN.
- Default viewer-request behavior references the published SPA function.
- WAF module receives the us-east-1 provider alias and exports the web ACL ARN
  to CloudFront. CloudFront's web_acl_id owns the association.
- Application and frontend outputs feed the GitHub inline policies. Keep these
  resource references precise; avoid module-wide IAM/application dependencies.

## Existing implementation and adoption decisions

Current structure:

```text
infra/
├── bootstrap/           # State-storage bucket/settings; separate S3 state
├── environments/
│   └── testing/       # Root configuration: provider, module calls, identity, state
└── modules/
    ├── network/       # VPC, subnets, gateways, routes, endpoints, security groups
    ├── registry/      # Imported backend ECR repository; no repository/cleanup policies
    ├── iam/           # Imported execution role, managed attachment, and inline policy
    ├── observability/ # Imported backend CloudWatch log group
    ├── application/   # Imported ECS cluster, capacity association, task, and service
    ├── configuration/ # Imported secret metadata; request defaults recorded in state
    ├── load_balancing/ # Imported ALB, target group, and HTTP listener
    ├── frontend/      # Imported bucket/settings/OAC/function/distribution/bucket policy
    ├── edge_security/ # Imported WAF web ACL; no customer-managed logging configuration
    └── database/      # RDS DB subnet group and PostgreSQL instance definition
```

Structure and ownership rules:

- Run Terraform from the environment directory. Its `main.tf` explicitly selects
  child modules through `source` paths. Terraform combines `.tf` files within a
  directory; it does not automatically load nested directories.
- Keep AWS provider configuration and authentication selection at the environment
  level. Child modules declare their provider requirements in `versions.tf` and
  inherit the configured provider; do not add independent login/provider setups
  inside each module.
- Testing's default provider remains eu-north-1. An additional aliased provider
  aws.us_east_1 selects us-east-1 using the same external credentials. Only the
  edge_security module receives it via providers={aws=aws.us_east_1}, for WAF
  scope CLOUDFRONT. Modules do not configure credentials themselves.
- Group resources by responsibility. Use descriptive files within a module, such
  as `subnets.tf`, `routes.tf`, and `security_group_rules.tf`. These filenames are
  conventions, not execution order. Resource references express dependencies.
- The environment owns its state, `.terraform/` working directory, and
  `.terraform.lock.hcl`. Child modules called from it share that state. Commit
  the dependency lock file; keep state, backups, saved plans, local variable
  files, credentials, and provider downloads ignored as configured in
  `infra/.gitignore`.
- `modules/database` accepts subnet IDs and the database security group ID from
  network outputs through testing's `main.tf`, which also supplies the existing
  KMS key ARN. The subnet group and PostgreSQL instance are imported; the latest full
  no-change plan confirmed their current agreement after the import controls were adjusted. Password management is intentionally omitted for this import; a fresh
  deployment needs a separate credential provisioning design. The instance has
  Terraform `prevent_destroy = true`; AWS deletion protection remains unchanged.
  `skip_final_snapshot = true` preserves the provider's import default, not an
  AWS setting. Only the request-only `apply_immediately` flag is ignored to avoid
  an update just to populate its imported default; revisit this when managing
  update timing. Design final-snapshot policy before production use. Do not
  broaden lifecycle ignores to hide actual database configuration differences.
  Add `environments/production` with separate state when production work begins.
  That directory is planned; avoid
  empty placeholder modules or one module per individual resource.
- The network module currently preserves testing-specific values. Before using
  it in production, introduce explicit inputs for environment differences.
  Define inputs in `variables.tf` and expose values needed by other modules in
  `outputs.tf`; connect modules through the environment rather than reaching
  directly into another module's internal resources.
- `modules/iam` describes the imported ECS task execution role and trust policy.
  Its AWS-managed policy attachment and secret-read inline policy are imported;
  the user confirmed a no-change plan. The inline policy receives the existing
  secret ARN through testing's `main.tf`; no secret values are read or managed.
  Manage these policies as separate
  `aws_iam_role_policy_attachment` and `aws_iam_role_policy` resources; do not use
  deprecated/exclusive policy arguments on `aws_iam_role` or recreate the
  AWS-managed policy document. Confirm role import before expecting no changes.
- `iam/github_oidc.tf` now describes the inspected GitHub IAM OIDC provider:
  issuer https://token.actions.githubusercontent.com, client_id_list containing
  sts.amazonaws.com, existing thumbprint and Name tag supplied by testing. Import
  and a no-change plan are confirmed. This AWS IAM identity-provider resource is distinct from Terraform's
  AWS provider plugin. CLI omits the issuer scheme; Terraform includes https://.
  Preserve the stored thumbprint, but do not confuse it with JWT signing keys.
  The OIDC provider alone grants no access. `github_deploy_role.tf` describes the
  inspected role/trust, with import and no-change plan confirmed: path /, max session 3600, no tags,
  description, or permissions boundary. prevent_destroy guards adoption. Its
  Federated principal references the imported OIDC ARN; preserve
  sts:AssumeRoleWithWebIdentity and StringEquals on aud=sts.amazonaws.com and
  the exact sub passed by testing, including owner/repository IDs and environment.
  Do not normalize the subject to a generic owner/repo string. This is separate
  from the ECS task execution role. No managed policies are attached.
  `github_ecr_policy.tf` describes ResolvaneGitHubECRPush as
  aws_iam_role_policy.github_ecr_push, with import confirmed in local state. It references the
  deployment role name and receives backend_repository_arn from registry's new
  output through testing. Preserve AuthenticateToECR (GetAuthorizationToken on *)
  and PushBackendImages (six inspected actions on that repository only).
  `github_ecs_policy.tf` now describes DeployResolvaneTestingECS as
  aws_iam_role_policy.github_ecs_deploy; import and a no-change plan are confirmed. Application's new
  outputs expose cluster ARN, service id (ARN), and task arn_without_revision;
  testing passes them to IAM. Preserve all five statements, Sids/actions,
  RunTask resource family:* plus cluster ArnEquals, DescribeTasks task-prefix/*,
  and PassRole to the existing execution role with PassedToService ecs-tasks.
  replace(:cluster/,:task/) derives the task prefix from the cluster ARN. Do not
  add broad module-level IAM/application depends_on; individual dependencies
  keep the execution role independent from the GitHub deployment policy.
  `github_frontend_policy.tf` now describes DeployResolvaneTestingFrontend as
  aws_iam_role_policy.github_frontend_deploy; import and a no-change plan are confirmed. Frontend's new
  outputs expose bucket/distribution ARNs, passed through testing to IAM.
  Preserve ListFrontendBucket (ListBucket on bucket), DeployFrontendFiles
  (GetObject/PutObject/DeleteObject on bucket/*), RefreshFrontendCache
  (CreateInvalidation/GetInvalidation on distribution). No caching changes or
  workflow invalidation steps are introduced by importing these permissions.
- `modules/observability` describes the backend CloudWatch log group, with its
  name and seven-day retention supplied by testing and `STANDARD` class. Import
  and a no-change plan are confirmed.
  ECS manages runtime log streams; do not add those to
  Terraform. IAM logging permissions and task logging configuration are separate.
- `modules/application` describes the imported ECS cluster: Container
  Insights disabled, ECS Exec logging `DEFAULT`, existing tags. Cluster import
  is confirmed in local state. Capacity provider associations (`FARGATE`,
  `FARGATE_SPOT`, empty default strategy) are declared in their separate resource,
  and import/plan success was confirmed by the user. These providers need no custom
  `aws_ecs_capacity_provider` resources. Task-definition code and its role/log
  wiring are added; revision 7 is imported with a user-confirmed no-change plan.
  Service code is added in `service.tf`; its import is confirmed in local state.
  The latest audit covers all 70 declared managed resources, including this service.
  ECS autoscaling inventory returned `ScalableTargets: []` for this service's
  DesiredCount dimension. No scaling target/policies need importing. Frontend S3
  inventory has begun; bucket import and a no-change plan are confirmed. The
  versioning and encryption imports and no-change plans are confirmed. Public
  access blocking is imported with a confirmed no-change plan. Ownership controls
  are imported with a confirmed no-change plan. OAC import and a no-change plan
  are confirmed; the SPA function is imported with a temporary publish-only ignore;
  its no-change plan is confirmed.
  Do not confuse ECS Exec logging with normal container logging, or available
  capacity providers with the service's actual task placement strategy.
- The deployed task definition was inspected at revision 7: Fargate/awsvpc,
  Linux/X86_64, CPU 512 and memory 1024, one essential backend container on port
  3000, a digest-pinned image, existing secret-key references, and `/health`
  container check. Preserve these inspected values, not older sizing assumptions.
  `awslogs-stream-prefix` is `ecs`. No task role is present in that revision.
  IAM exposes `task_execution_role_arn` and observability exposes
  `backend_log_group_name`; testing's `main.tf` now passes these into application
  inputs alongside the inspected image/family, non-secret environment variables,
  log Region, and secret ARN. `task_definition.tf` matches revision 7 without a
  task role or tags and without retrieving secret values. Its container document
  uses `jsonencode` and ECS JSON field names, not Terraform nested blocks.
  `prevent_destroy` blocks replacement/deregistration during adoption while the
  resource definition remains present. This is a baseline of the inspected
  revision, not automatic tracking of CI releases; do not add broad ignores to
  force a no-change plan. The exact-revision import and no-change plan are confirmed.
  The backend release workflow renders/deploys revisions from the same family.
  Service ownership is explicit: ignore only `task_definition` on the service so
  GitHub releases select the deployed revision; Terraform manages its other
  infrastructure settings. The imported task definition remains a baseline,
  without automatic tracking of CI revisions. Coordinate intentional baseline
  updates with the release workflow.
  Service settings preserve desired count 1; FARGATE weight 1/base 0 (no
  launch_type); LATEST platform/REPLICA; private backend subnets/SG, no public IP;
  backend target group and backend:3000; ECS/ROLLING, bake 0, min healthy 100%,
  max 200%; circuit-breaker rollback enabled; 60s grace; AZ rebalance ENABLED;
  Exec disabled; managed tags true, propagation NONE, no custom tags. No service
  discovery, Service Connect, or placement rules. Autoscaling inventory confirmed
  no scalable target; desired count remains Terraform-managed, with no ignore.
  The load-balancing target ARN output depends on the listener; IAM role ARN
  output depends on its attached and inline policies. The service depends on
  cluster capacity association. These ensure readiness before starting tasks.
  No explicit service iam_role is set for awsvpc; ECS uses its service-linked role.
- `modules/configuration` describes imported backend secret metadata only.
  Its first plan showed the Terraform-only defaults `recovery_window_in_days = 30`
  and `force_overwrite_replica_secret = false` absent from imported state. They
  are now explicit in code. Provider 6.74.0 was checked: changes limited to these
  fields do not issue AWS mutation calls. A reviewed saved-plan apply to record
  them in state is confirmed by inspecting local state; the latest full no-change
  plan is confirmed by the user. Do not add ignore
  rules or manually edit state just to suppress these defaults. The recovery
  window is used on future deletion, not a current deletion or retention policy.
  Testing supplies the name, and its `backend_secret_arn`
  output now feeds IAM and task-definition inputs instead of repeated literals.
  Metadata inspection reported no tags, description, custom KMS key, rotation
  configuration, or replicas. Preserve default encryption by omitting the key.
  `prevent_destroy` guards deletion/replacement while the definition exists.
  Never retrieve/manage secret values or their versions/stages during this import;
  no `aws_secretsmanager_secret_version` resource or value data source is used.
  The provider reads its resource policy on refresh; imported state records none.
- `modules/load_balancing` describes the imported internet-facing IPv4 ALB.
  Network outputs supply the two public subnets and ALB SG
  through testing's `main.tf`. Preserve the inspected tags (including
  `ManagedBy = manual`) and ALB attributes during adoption. S3 access/connection/
  health-check logs are disabled with no bucket, so optional logging blocks are
  omitted. Installed provider schema was checked; it does not expose the newer
  TLS key-exchange-header attribute (observed disabled). Do not invent unsupported
  arguments. DNS/hosted-zone values are AWS-generated. The backend target group
  is imported from `target_groups.tf`; the HTTP listener definition is added in
  `listeners.tf` and is imported. ECS service import is also confirmed. The
  target group's VPC comes from the network module output.
  Preserve IP/IPv4 targets, HTTP/HTTP1 port 3000, round robin, 300s drain, no slow
  start, disabled stickiness, inherited cross-zone balancing, and no tags. Health
  check: HTTP /health on traffic-port, 30s interval, 5s timeout, healthy 5,
  unhealthy 2, matcher 200. Target-group health thresholds are count 1 with
  percentages off. The listener connects ALB/group; ECS dynamically registers
  task IPs. Do not define static task-IP target attachments or confuse ALB health
  checks with the ECS container health check.
  Listener inventory: HTTP port 80, Server response header enabled, no custom
  response-header values or tags, one default forward action only. Preserve order
  1, target weight 1, forward-action stickiness disabled with duration 3600.
  Provider import guidance requires both top-level and nested forward target
  ARNs; they reference the same target group. Default action is managed inside
  the listener, not as a separate listener-rule resource. No additional path/host
  rules or HTTPS listener were found; do not invent them during import.
- `modules/frontend` declares the S3 bucket, versioning, default encryption,
  public-access block, and ownership controls, with its
  name supplied by testing and `prevent_destroy` while the definition exists.
  Bucket/versioning/encryption imports and no-change plans are confirmed. Default encryption
  is described in `bucket_encryption.tf` with AES256 and the returned
  bucket_key_enabled=true flag. No KMS key is introduced.
  `bucket_public_access.tf` preserves all four public-access block flags as true;
  its import and no-change plan are confirmed. It references the bucket ID; it is separate from the
  bucket policy that grants CloudFront access.
  `bucket_ownership.tf` preserves BucketOwnerEnforced (bucket account owns
  objects; ACLs disabled) and references the bucket ID. Its import and no-change
  plan are confirmed.
  `bucket_versioning.tf` references the bucket ID and preserves status Enabled.
  This manages the setting, not individual object versions. Release workflows
  manage uploaded object contents. Do not
  manage uploaded frontend files as Terraform resources. Use separate resources
  for versioning, encryption, ownership, public-access block, and policy rather
  than deprecated inline bucket arguments; all declared frontend resources
  are imported and covered by the latest no-change plan.
  Inspected settings: eu-north-1, no tags, versioning Enabled, SSE-S3 AES256 with
  BucketKeyEnabled reported true, all public-access block flags true, ownership
  BucketOwnerEnforced. Bucket Keys are an SSE-KMS optimization, not a general
  encryption toggle; preserve returned settings during adoption.
  Existing bucket policy grants CloudFront GetObject on bucket objects, scoped
  to the existing distribution ARN (private inventory). Version 2008-10-17, ID
  PolicyForCloudFrontPrivateContent, Sid AllowCloudFrontServicePrincipal.
  `origin_access_control.tf` declares the inspected S3 OAC: name supplied by
  testing, signing_behavior always, signing_protocol sigv4, description explicitly
  empty to preserve the existing configuration instead of the provider default.
  Its import and no-change plan are confirmed. Its resource ID connects to the distribution's S3
  origin; OAC signs requests, while the separate bucket policy grants access.
  Distribution origin inventory confirmed S3/OAC and ALB (http-only port 80).
  Behavior inventory confirmed default S3, /api/* ALB (seven methods), /health
  ALB (GET/HEAD); all https-only and compressed. All three reference AWS-managed
  CachingDisabled (all TTLs zero) and AllViewerExceptHostHeader (all cookies/query
  strings and headers except Host). Reference these managed policies, not copies.
  Only default associates the SPA function at viewer-request.
  Distribution tags inspected: one Name tag, existing value in private inventory;
  preserve it even though its name mentions backend and the distribution serves both.
  `function.tf` declares the inspected function with runtime cloudfront-js-2.0,
  empty comment, publish=true, name supplied by testing, and chomp(file()) reading
  module-local spa-routing.js. That file preserves user-supplied LIVE code:
  final URI segment without a dot rewrites to /index.html; URL is not redirected.
  Function import is confirmed. Initial plan showed a local final-newline mismatch
  and publish=true absent from imported state. chomp() fixes the code mismatch;
  local state code equals the captured LIVE code without the added final newline.
  The user confirmed only publish=true remains. Applying it calls AWS publish,
  not a state-only normalization. A temporary ignore_changes=[publish] preserves
  that unset instruction during read-only adoption; the user confirmed No changes.
  Remove this ignore before managing function updates: otherwise imported publish
  may stay unset and code updates may affect DEVELOPMENT without publishing LIVE.
  Code/runtime checks remain active. No manual state edit was introduced.
  `distribution.tf` now references its ARN on the default viewer-request behavior;
  distribution import and no-change plan are confirmed. `policies.tf` reads AWS-managed policies by name.
  Testing passes ALB DNS from load_balancing.backend_domain_name plus the exact
  existing backend origin ID, WAF ARN, and distribution tags. The S3 origin uses
  the bucket regional domain for origin ID/hostname and the imported OAC ID.
  Preserve /api/* then /health ordering, all HTTPS-only/compressed, all current
  caching disabled. General settings: enabled, index.html, PriceClass_All,
  HTTP/2, IPv6, default certificate/TLSv1, no aliases/geo restriction/custom
  errors/legacy access logging. No custom ACM certificate is needed.
  Omit disabled Origin Shield and legacy empty S3 OAI blocks to match provider
  representation. No S3 read-timeout field exists in installed provider schema.
  Distribution prevent_destroy guards deletion/replacement during adoption.
  WAF association is preserved as an ARN input, now from edge_security's output;
  its web ACL is imported with a confirmed no-change plan. `bucket_policy.tf` describes the existing single bucket
  policy with jsonencode, preserving Version/Id/Sid, CloudFront service principal,
  GetObject on the bucket ARN plus /*, and StringEquals AWS:SourceArn referencing
  the imported distribution ARN. No repeated literal resource ARNs are needed.
  Bucket policy import and no-change plan are confirmed. Optional S3 inventory
  confirmed no lifecycle rules, no CORS configuration, and no website hosting
  (the corresponding NoSuch*Configuration responses). get-bucket-logging returned
  no configuration. No resources are added for these absent settings; do not
  enable them as part of adoption. Other optional features have not been assumed.

- `modules/edge_security` describes the inspected WAF web ACL in us-east-1,
  scope CLOUDFRONT, existing name supplied by testing. It preserves default Allow,
  three AWS-managed groups (AmazonIpReputationList/CommonRuleSet/KnownBadInputsRuleSet),
  group-level Count overrides, priorities 0/1/2, metrics/sampling enabled, empty
  description, and no tags. These groups observe matches rather than block;
  review enforcement before production, do not change it during adoption.
  Inline rules preserve the existing simple web ACL in one resource; no custom
  rule groups are created. prevent_destroy guards adoption. Import and a no-change
  plan are confirmed. GetLoggingConfiguration returned WAFNonexistentItemException:
  no customer-managed logging configuration to import; the web ACL itself exists.
  Its web_acl_arn output feeds frontend through testing. CloudFront's web_acl_id
  owns the association; do not add aws_wafv2_web_acl_association for CloudFront.
  OnSourceDDoSProtectionConfig returned by AWS is unsupported in installed
  provider 6.74.0 schema and remains unmanaged; do not invent arguments.
  Capacity and response metadata are computed. Sampled requests/metrics are not
  full logging. GitHub OIDC, its deployment role, and all three inline policies
  are imported; those permissions are separate from the ECS task execution role.

- **Required before production Terraform:** the user explicitly deferred frontend
  caching improvements until after current import/adoption, but before creating
  production Terraform. Do not change AWS caching or deployment headers now.
  Later update Terraform and apply the reviewed change to testing AWS; also update
  frontend deployment Cache-Control headers. Cache hashed JS/CSS assets for a long
  time (immutable names); keep index.html and config.js fresh; retain disabled
  caching for API/health. Check SPA route rewrites, release switching, and rollback
  behavior. Align CloudFront cache policies with object headers, verify behavior,
  then carry the reviewed design into production. No caching improvement is
  implemented yet; all current CloudFront behaviors have caching disabled.

Authentication, changes, and verification:

- Local learning uses IAM Identity Center SSO profiles: resolvane-readonly for
  inspection and resolvane-infrastructure for provisioning using an existing
  infrastructure permission set. The AWS provider reads the
  selected profile and cached credentials; do not put access keys in Terraform.
  Check the intended account and role before AWS operations. Read-only access
  supports inspection and local imports, not AWS infrastructure changes. The
  user successfully created the state bucket with the infrastructure profile;
  this does not mean a dedicated Terraform automation role has been created.
- Shared remote state with native S3 locking is configured for both roots.
  Automated Terraform deployments with OIDC, a dedicated IAM role, and reviewed
  plan/apply workflows remain future work. Reuse the imported GitHub OIDC provider,
  but keep Terraform execution permissions separate from application deployment.
  No CI role/workflow was added before the user's branch/commit checkpoint.
- Moving a resource into a module changes its Terraform address. Preserve its
  association with the existing AWS resource using explicit `moved` blocks when
  a migration is needed. The initial network module migration was already
  completed with `terraform state mv`; its redundant `moved.tf` was removed.
  Do not reintroduce those mappings for the current local state. Teammates
  managing the same infrastructure should use shared state once configured,
  not independent copies. Use `terraform state mv` only
  when deliberately needed, explain its local state effect, and avoid creating
  unnecessary intermediate backups. Never manually edit state JSON.
- Run `terraform fmt -recursive -check` and `terraform validate` for Terraform
  changes. Run `terraform init` after changing module sources or provider
  requirements. Review `terraform plan` against AWS; import-only or structural
  work should propose no AWS resource changes. Clearly distinguish successful
  local validation from an actual AWS plan and commands the user still needs
  to run. Do not run an infrastructure-changing apply as part of restructuring.
- Keep the private AWS inventory in the ignored
  `docs/AWS-INFRASTRUCTURE-HANDOVER.md`. Do not copy account-specific inventory
  or secrets into shared agent context unnecessarily.

Teaching and collaboration:

The user is new to Terraform and wants to learn one concept at a time. Before
introducing a file, block, or command, explain its purpose in plain language,
where it belongs, who creates it, and whether it changes local files, state, or
AWS. Distinguish names we choose from Terraform/provider-defined keywords and
resource types. Explain references and dependencies explicitly. State which
commands you already ran and which commands the user should run next. Do not
silently advance through several new concepts or generate the entire remaining
infrastructure at once.
