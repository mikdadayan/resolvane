# Terraform infrastructure

AI agents must also read [CLAUDE.md](CLAUDE.md) in this directory for the current
resume point, teaching approach, adoption exceptions, and deferred decisions.

Run Terraform from `infra/environments/testing`. This directory is the root
configuration: it selects modules and owns the provider configuration, dependency
lock file, and state.

State-storage preparation now has a separate root at `infra/bootstrap`; run its
commands from that directory. The user created its bucket, versioning,
public-access block, default SSE-S3 encryption, ownership controls, and HTTPS
client restriction: 6 resources are recorded in bootstrap's separate state.
The user confirmed a fresh no-change bootstrap plan. Testing's state has migrated
to S3 with native locking; its subsequent plan proposed no AWS resource changes,
only a caller_arn output change after switching SSO profiles. Bootstrap's state
has also migrated, using bootstrap/terraform.tfstate; the user confirmed its
post-migration No changes plan. Both roots now use S3/native locking.
See [bootstrap/README.md](bootstrap/README.md).

Current checkpoint: all 70 declared managed resources are recorded in testing's
state (now migrated to S3), with no declared resources missing from state and no managed state
entries lacking a declaration. The user confirmed a full no-change plan after
the last GitHub deployment policy import. This checks our declared scope; it is
not a full inventory of every resource in the AWS account. State and private AWS
inventory remain ignored by Git. Testing state/locking is active; Terraform CI
is future work. The next learning step is dedicated Terraform CI authentication
and reviewed plan/apply workflows, separate from application deployment.

The first CI addition is modules/iam/github_terraform_plan_role.tf: a plan role
with a GitHub OIDC trust policy, now created in AWS. Testing/main.tf supplies
its name and exact subject separately from the existing deploy-role inputs.
The current subject matches the same testing GitHub environment (including the
repository's immutable owner/repository IDs). Its permission file attaches the
AWS-managed ReadOnlyAccess policy and adds an inline policy granting
GetObject/PutObject/DeleteObject on testing's exact S3 .tflock object. The managed
policy provides account-wide reads, including state. The applied inline policy
allows lock writes/deletion. The additional inline policy StoreTestingTerraformPlans
allows PutObject only under plans/testing/* for saved private plans; it grants
no state writes. This is not isolation from reading bootstrap state.
The lock ARN supplied by main.tf must match backend.tf's state key plus .tflock.
The user applied the reviewed saved plan using resolvane-role-setup and reported
3 added, 0 changed, 0 destroyed: role, managed-policy attachment, and inline policy.
The original 70-resource adoption checkpoint predates these three additions;
the initial testing total became 73. The user then reviewed/applied the additional
artifact-storage policy and confirmed a fresh No changes plan. The expected
applied testing total is now 74; this is not a new remote-state inventory audit.
No apply role is added at this step. Trust uses the same web-identity mechanism as the
console wizard; Terraform expresses it as assume_role_policy JSON.

The first Terraform workflow is .github/workflows/terraform-plan.yml. It is a
manual testing plan from master, using the testing GitHub environment and its
AWS_TERRAFORM_PLAN_ROLE_ARN/AWS_REGION/AWS_TERRAFORM_PLAN_BUCKET variables. The
user reported adding both the role ARN and plan-bucket variables.
Use the existing private state-storage bucket as its value. It checks formatting,
installs Terraform 1.17.1, assumes the
plan role with OIDC, initializes the existing S3 backend with the committed
provider lock, validates, displays a plan, saves testing.tfplan, and uploads that
binary to plans/testing/<run-id>/<attempt>/<commit>/testing.tfplan in private S3.
It records the exact S3 version, SHA256 checksum, key/bucket and source commit in
job outputs and the run summary. Existing-key uploads are rejected and a missing
version fails the job. No binary/state is uploaded as a GitHub artifact: this
repository is public, and saved plans can contain sensitive information. The
future apply must retrieve the exact recorded version and verify checksum/commit.
Plan retention/cleanup is still a production design task. The workflow never
applies. Concurrency and S3 locking protect the testing state. PR
automation and reviewed apply are not implemented yet. The YAML must reach the
default branch before Run workflow is available; no successful Actions run has
been confirmed. A caller_arn output difference is expected when switching from
local SSO to the GitHub role.

The agreed next order is to verify this manual plan/upload, then design and test
an approved apply flow independently, then coordinate infrastructure with backend
and frontend releases, and enable automatic triggers after those rules are agreed.
The premature local PR/push triggers and extra preview trust were discarded at
the user's request. The workflow remains manual-only; no preview environment is
required. Separate deployment procedures may have explicit dependencies when a
release needs both infrastructure and application changes. This does not mean
running every procedure for every release. CI-role administration, state/artifact
access, approval and application release permissions remain separate concerns.

The first manual verification reached AWS successfully but failed validation:
the testing dependency lock file lacked the Linux h1 checksum needed by the
runner's cached AWS provider package. The local fix was generated with:

```sh
terraform providers lock -platform=darwin_arm64 -platform=linux_amd64 registry.terraform.io/hashicorp/aws
```

Run this from infra/environments/testing when updating its supported platforms.
It verifies publisher packages and updates dependency checksums, not state or
AWS infrastructure. AWS provider 6.74.0 and its version constraint are unchanged.
Keep -lockfile=readonly in CI. The fix must reach master before a NEW manual run;
rerunning an old workflow commit does not pick up a newer lock file. Plan/upload
have not yet been verified successfully in GitHub.

```text
infra/
├── bootstrap/           # State-storage bucket/settings; separate S3 state
├── environments/
│   └── testing/
│       ├── backend.tf       # Active S3 backend with native state locking
│       ├── main.tf          # Selects modules and supplies environment settings
│       ├── providers.tf     # Configures the AWS provider and region
│       ├── versions.tf      # Declares Terraform and provider requirements
│       ├── identity.tf      # Reads the authenticated AWS identity
│       └── outputs.tf       # Displays the account ID and caller ARN
└── modules/
    ├── application/
    │   ├── versions.tf      # Declares the AWS provider requirement
    │   ├── variables.tf     # Accepts cluster/task settings and resource references
    │   ├── cluster.tf       # Describes the existing ECS cluster
    │   ├── capacity_providers.tf # Describes cluster/provider associations
    │   ├── task_definition.tf    # Describes the inspected backend task revision
    │   ├── service.tf            # Connects task, cluster, private networking, and ALB
    │   └── outputs.tf            # Exposes cluster/service/task-family ARNs for deployment IAM
    ├── configuration/
    │   ├── versions.tf      # Declares the AWS provider requirement
    │   ├── variables.tf     # Accepts the existing secret name
    │   ├── secrets.tf       # Describes secret metadata only
    │   └── outputs.tf       # Exposes the secret ARN without reading its value
    ├── database/
    │   ├── versions.tf      # Declares the AWS provider requirement
    │   ├── variables.tf     # Accepts subnet IDs, security group ID, and KMS key ARN
    │   ├── instance.tf      # Describes the existing RDS PostgreSQL instance
    │   └── subnet_group.tf  # Describes the existing RDS DB subnet group
    ├── edge_security/
    │   ├── versions.tf      # Declares the AWS provider requirement
    │   ├── variables.tf     # Accepts the existing web ACL name
    │   ├── web_acl.tf       # Preserves the three managed groups in Count mode
    │   └── outputs.tf       # Passes the web ACL ARN to CloudFront
    ├── frontend/
    │   ├── versions.tf      # Declares the AWS provider requirement
    │   ├── variables.tf     # Accepts the existing frontend bucket name
    │   ├── bucket.tf        # Describes the imported frontend bucket
    │   ├── bucket_versioning.tf # Describes its imported Enabled versioning
    │   ├── bucket_encryption.tf # Describes its imported default encryption
    │   ├── bucket_public_access.tf # Preserves all four public-access blocks
    │   ├── bucket_ownership.tf # Preserves bucket ownership with ACLs disabled
    │   ├── origin_access_control.tf # Describes signed CloudFront requests to S3
    │   ├── function.tf      # Describes the published frontend routing function
    │   ├── spa-routing.js   # Preserves the inspected LIVE JavaScript
    │   ├── policies.tf      # Reads AWS-managed cache and origin-request policies
    │   ├── distribution.tf  # Connects both origins and all three behaviors
    │   ├── bucket_policy.tf # Allows this distribution to read frontend objects
    │   └── outputs.tf       # Exposes bucket/distribution ARNs for deployment IAM
    ├── iam/
    │   ├── versions.tf             # Declares the AWS provider requirement
    │   ├── variables.tf            # Accepts role name, account, region, and secret ARN
    │   ├── outputs.tf              # Exposes the execution role ARN
    │   ├── task_execution_role.tf  # Describes the ECS execution role and trust
    │   ├── task_execution_policies.tf # Managed policy attachment and inline secret policy
    │   ├── github_oidc.tf          # Describes GitHub's AWS IAM identity provider
    │   ├── github_deploy_role.tf   # Describes the deployment role and exact OIDC trust
    │   ├── github_ecr_policy.tf    # Scopes GitHub image pushes to the backend repository
    │   ├── github_ecs_policy.tf    # Preserves ECS deployment and PassRole permissions
    │   └── github_frontend_policy.tf # Preserves S3 deployment/invalidation permissions
    ├── load_balancing/
    │   ├── versions.tf      # Declares the AWS provider requirement
    │   ├── variables.tf     # Accepts ALB/target group names, network references, and ALB tags
    │   ├── alb.tf           # Describes the existing Application Load Balancer
    │   ├── target_groups.tf # Describes the existing backend target group
    │   ├── listeners.tf     # Connects the ALB's HTTP listener to the target group
    │   └── outputs.tf       # Exposes the target ARN after listener association
    ├── registry/
    │   ├── versions.tf      # Declares the AWS provider requirement
    │   ├── variables.tf     # Accepts the repository name
    │   ├── repository.tf    # Describes the existing backend ECR repository
    │   └── outputs.tf       # Exposes the backend repository ARN
    ├── observability/
    │   ├── versions.tf      # Declares the AWS provider requirement
    │   ├── variables.tf     # Accepts log group name and retention
    │   ├── outputs.tf       # Exposes the backend log group name
    │   └── log_groups.tf    # Describes the backend CloudWatch log group
    └── network/
        ├── versions.tf              # Declares which provider this module needs
        ├── outputs.tf               # Exposes database/ALB subnet and security group IDs
        ├── vpc.tf                   # VPC and its DNS settings
        ├── subnets.tf               # Public, backend, and database subnets
        ├── gateways.tf              # Internet gateway, NAT gateway, and Elastic IP
        ├── route_tables.tf          # Route tables and subnet associations
        ├── routes.tf                # Internet routes through the gateways
        ├── endpoints.tf             # Gateway/interface endpoints and S3 association
        ├── security_groups.tf       # Security group definitions
        └── security_group_rules.tf  # Separate inbound and outbound rules
```

`environments` and `modules` are our folder naming conventions. Terraform loads
the network directory because `main.tf` explicitly references it with a `module`
block; Terraform does not automatically search subdirectories.

Testing has a default AWS provider for eu-north-1 and an aliased `aws.us_east_1`
provider for us-east-1. Both use the externally selected SSO credentials; the
alias selects a Region, not a new login or account. `edge_security` receives the
aliased provider through `providers = { aws = aws.us_east_1 }`, because WAF scope
CLOUDFRONT requires us-east-1. Other modules keep the default provider.

The network module inherits the AWS provider configured in testing. It does not
have separate credentials, a separate state file, or a separately initialized
`.terraform` directory. Its provider requirements are declared in its own
`versions.tf`, while the environment chooses the provider configuration.

The registry module describes the existing backend ECR repository, using its
name supplied by testing's `main.tf`. It preserves immutable image tags,
`scan_on_push = false`, AES256 encryption, and no tags. The repository is imported.
AWS inspection confirmed there is no repository access policy or lifecycle
cleanup policy, so neither is defined in Terraform. IAM role policies provide
the existing access. Docker image contents are managed by application release workflows,
not by this repository resource.

The IAM module describes the existing ECS task execution role, its trust policy,
AWS-managed policy attachment, and inline secret-read policy. All three are
imported, and the user confirmed a no-change plan after the inline policy import.
Testing supplies the existing role name, the authenticated account ID, and the
ECS source Region. `jsonencode` converts the Terraform policy object into the
JSON document IAM expects. The trust policy preserves the ECS tasks principal
and account/Region conditions; it does not grant ECR, logging, or secret access.
The attachment references `AmazonECSTaskExecutionRolePolicy` by ARN; Terraform
manages the connection, not AWS's policy contents. The custom secret-read inline
policy is a separate `aws_iam_role_policy` resource whose `role` attribute connects
it to the execution role. Testing supplies only the existing secret ARN, not its
value; the policy permits `secretsmanager:GetSecretValue` on that one secret.
Do not add deprecated or exclusive policy management to the role itself.

`iam/github_oidc.tf` describes the existing GitHub IAM OIDC provider, distinct
from Terraform's AWS provider plugin. Preserve issuer https://token.actions.githubusercontent.com,
audience sts.amazonaws.com, and the thumbprint/tag supplied by testing. AWS CLI
returns the issuer without the https:// prefix; Terraform's url includes it.
The thumbprint is preserved as stored configuration; do not describe it as the
GitHub token-signature verification key. Import and a no-change plan are confirmed. This provider alone
does not grant deployment permissions. `github_deploy_role.tf` now describes the
inspected deployment role and trust policy; its import and no-change plan are
confirmed. Testing passes
the exact subject (including repository/owner IDs and environment), and the trust
references the imported OIDC provider ARN. Preserve StringEquals for sub/aud,
AssumeRoleWithWebIdentity, path /, max session 3600, no tags/description/boundary.
prevent_destroy guards adoption. Do not normalize the exact subject to a generic
owner/repo string. This role is separate from the ECS task execution role.
Managed-policy inspection returned none. `github_ecr_policy.tf` now describes
ResolvaneGitHubECRPush as aws_iam_role_policy.github_ecr_push, connected through
role=aws_iam_role.github_deploy.name; import is confirmed in local state. Preserve
AuthenticateToECR (GetAuthorizationToken on *) and PushBackendImages (the six
inspected actions on the backend repository only). Registry's new
backend_repository_arn output passes through testing to the IAM input; no
repository ARN literal is repeated in the policy. `github_ecs_policy.tf` now
describes DeployResolvaneTestingECS; import and a no-change plan are confirmed.
Application outputs pass
cluster/service/task-family ARNs through testing to IAM. Preserve all five
statements, their actions and Sids, RunTask's cluster condition, and PassRole's
restriction to the existing execution role and ecs-tasks.amazonaws.com.
The task family uses arn_without_revision plus :*; the DescribeTasks ARN prefix
comes from replacing :cluster/ with :task/ in the cluster ARN. Service id is its
ARN. Do not add module-wide depends_on between IAM and application: the execution
role and GitHub deployment policies have separate resource dependencies.
`github_frontend_policy.tf` now describes DeployResolvaneTestingFrontend as
aws_iam_role_policy.github_frontend_deploy; import and a no-change plan are confirmed. Frontend's new
bucket_arn/distribution_arn outputs pass through testing to IAM. Preserve the
three statements and Sids: ListBucket on the bucket, GetObject/PutObject/DeleteObject
on bucket objects, and CreateInvalidation/GetInvalidation on the distribution.
Add each separately as aws_iam_role_policy; do not use inline_policy or exclusive arguments on the role.
Preserve their inspected scopes, actions, conditions and statement IDs; workflow
invalidation permission is not proof that invalidations are currently used.

The configuration module describes backend secret metadata only. Its name is
supplied by testing; the ARN output connects the IAM policy and ECS secret-key
references without repeated ARN literals. The secret is imported. Its first plan
showed only two Terraform request defaults missing from imported state:
`recovery_window_in_days = 30` and `force_overwrite_replica_secret = false`.
Both are explicit in code. Provider 6.74.0's update path performs no AWS mutation
for changes limited to these two fields; a reviewed saved-plan apply can record
them in state. Local state now contains both values, confirming normalization.
The latest full no-change plan is confirmed by the user.
Do not manually edit state or add lifecycle ignores to hide these defaults.
The recovery window is a future deletion-request option, not secret retention
or a deletion currently being scheduled. The replica flag affects future replica
creation only; no replicas are configured.
The inspected secret has no description, tags, custom KMS key,
rotation configuration, or replicas reported. Omitting `kms_key_id` preserves
the default AWS-managed Secrets Manager encryption behavior. `prevent_destroy`
blocks Terraform deletion/replacement while the resource definition is present.
No secret-value resource or data source is declared; current/previous versions
and their stage labels remain managed outside Terraform. Any resource policy
is read by the provider during refresh; the imported state records no policy.

The load-balancing module currently describes the existing internet-facing IPv4
ALB. Its two public subnets and ALB security group come from network outputs,
passed through testing's `main.tf`; its DNS name and hosted-zone ID are generated
by AWS. Existing tags include `ManagedBy = manual`, which is preserved during
adoption. The ALB, target group, and HTTP listener are imported. Inspection
confirmed only the listener's default rule;
no separate `aws_lb_listener_rule` is needed for that default action.

ALB inspection confirmed a 60-second idle timeout, 3600-second client keep-alive,
HTTP/2 and cross-zone balancing enabled, deletion protection disabled, defensive
desync mitigation, append-mode X-Forwarded-For handling, and the other inspected
header/WAF/zonal-shift options disabled. Disabled S3 access, connection, and
health-check logs have no bucket configured, so their optional blocks are omitted.
The installed AWS provider does not expose the newer TLS key-exchange-header
attribute; it remains unmanaged and was observed disabled. Do not invent a
provider argument for it. AWS's IPv6 source-NAT prefix flag is not configured
for this IPv4 ALB. ALB access logs are distinct from ECS container CloudWatch logs.

The backend target group uses IPv4 IP targets and HTTP/HTTP1 on port 3000 in the
existing VPC, supplied through `module.network.vpc_id`. It has no tags; do not
reuse the ALB's tags for it. Preserve round-robin routing, 300-second deregistration
delay, zero slow start, disabled LB-cookie stickiness (duration 86400), anomaly
mitigation off, and cross-zone settings inherited from the ALB. Its HTTP `/health`
check uses `traffic-port`, interval 30, timeout 5, healthy threshold 5, unhealthy
threshold 2, and matcher 200. DNS failover and unhealthy-state routing thresholds
both preserve count 1 with percentages off. These ALB checks are separate from
the ECS container health-check command. The listener will connect ALB to target
group; the ECS service will register task IPs. Do not import runtime task IPs as
static `aws_lb_target_group_attachment` resources.

`listeners.tf` describes the HTTP listener on port 80. It references the ALB ARN
and forwards by default to the existing backend target group (weight 1, action
order 1). Preserve disabled forward-action group stickiness with duration 3600;
this is separate from stickiness inside the target group. Provider import
guidance requires both the top-level default-action target ARN and the matching
nested `forward.target_group` ARN to avoid differences; these identify the same
group. The listener has no tags or custom response-header values and keeps the
ALB Server response header enabled. No HTTPS listener, certificate, or extra
host/path rule is added. A fresh full plan verifies current agreement with AWS.

The observability module currently describes the existing backend CloudWatch
log group: testing supplies its name and seven-day retention, and the class is
`STANDARD`. It has no tags or explicitly associated KMS key in the inspected
configuration. The log group is imported and covered by the latest confirmed
full no-change plan.
ECS creates log streams at runtime; do not import individual streams or log
events. The execution role's logging permissions and the task definition's
logging configuration are separate from this log group resource.

The application module currently describes the existing ECS cluster,
with Container Insights disabled, ECS Exec logging set to `DEFAULT`, and the
inspected project/environment tags. The cluster is imported. `FARGATE` and
`FARGATE_SPOT` are associated capacity providers, with no default strategy;
their separate association resource is imported, and the user confirmed the
import/plan succeeded. The providers are AWS-managed, so no custom
`aws_ecs_capacity_provider` resources are created. Provider availability does
not mean tasks actually use Spot.
Task-definition revision 7 is imported and the user confirmed a no-change plan.
The service is described in `service.tf` and imported in local state. The current
declaration/state audit confirms 70 managed resources across all modules.
ECS autoscaling inventory returned an empty scalable-target list for this service.
Frontend, CloudFront, WAF, and GitHub deployment IAM imports are complete in the
declared scope, with the latest full no-change plan confirmed by the user. ECS Exec
logging is distinct from container stdout/stderr
logging through the task definition's `awslogs` configuration.

The service's deployed task definition was inspected at revision 7: Fargate,
`awsvpc`, Linux/X86_64, 512 CPU units, 1024 MiB memory, one essential `backend`
container on TCP port 3000, a digest-pinned image, secret JSON-key references,
and a `/health` container check. Its `awslogs` stream prefix is `ecs`.
IAM and observability expose `task_execution_role_arn` and
`backend_log_group_name`; testing's `main.tf` passes these outputs into the
application module. It also supplies the inspected image, family, public
environment variables, logging Region, and existing secret ARN. Secret JSON-key
references are constructed without reading secret values. Cluster tags are not
applied to the task definition because the inspected revision has no tags.

`task_definition.tf` uses `jsonencode` for the ECS container document. Fields
such as `portMappings`, `logConfiguration`, and `healthCheck` follow ECS JSON
field names; these are not Terraform nested blocks. AWS-returned fields such
as status, revision, capabilities, and registration details are omitted.
CPU/memory, architecture, health-check settings, container/port names, and log
stream prefix preserve testing values and need review before production reuse.

The task resource is an import baseline for the inspected revision, not a
tracker of every CI release. `prevent_destroy` blocks Terraform replacement or
deregistration while its resource definition remains present; review this guard
when deliberately changing baseline settings. No broad lifecycle ignores or
automatic tracking of the latest revision are added. The exact inspected ARN
was imported and its plan matched. Do not apply a plan to create a duplicate
revision instead of importing.
`.github/workflows/deploy-backend.yml` renders the task family with a new image
and deploys a new revision. The service deliberately ignores only `task_definition`
changes: the workflow owns deployed revision selection, while Terraform owns the
service's other infrastructure settings. The resource references the imported
baseline revision for initial creation. This does not make the task-definition
resource track the latest CI revision or disable checks on its baseline settings.
Coordinate deliberate baseline changes with the release process.
Do not import AWS-returned status/capability/registration metadata as arguments,
retrieve secret values, or invent a task role: this inspected revision has only
an execution role.

The frontend module declares the S3 bucket, versioning, default encryption, and
public-access block, and ownership controls, all imported with no-change plans.
Testing supplies its name; it is in the provider's Region, `eu-north-1`, with no
tags. The bucket is imported and the user confirmed a no-change plan.
Versioning and default encryption are imported and the user confirmed no-change
plans. Public access blocking is imported with a confirmed no-change plan;
all four flags remain true and it references the bucket ID.
`prevent_destroy` guards deletion/replacement
while its resource definition remains present. Application release workflows
manage uploaded objects; do not import individual frontend assets as Terraform
objects. `bucket_versioning.tf` references `aws_s3_bucket.assets.id` and preserves
`versioning_configuration.status = Enabled`. This manages the bucket setting,
not individual object versions. Default encryption references the same bucket ID
and preserves AES256 plus the returned bucket-key flag. No KMS key is introduced.
`bucket_ownership.tf` references the same bucket ID and preserves
`BucketOwnerEnforced`: the bucket account owns objects and ACLs are disabled.
Its import and no-change plan are confirmed. The bucket policy is also imported
with a confirmed no-change plan.
Use separate provider resources rather than deprecated inline bucket arguments.

Inspected S3 settings: versioning `Enabled`; default SSE-S3 `AES256` encryption
with the API reporting `BucketKeyEnabled = true`; all four Block Public Access
flags true; ownership `BucketOwnerEnforced` (ACLs disabled); no tags. Bucket Keys
are a separate SSE-KMS optimization, not the encryption enable switch. Preserve
the inspected configuration during import rather than silently changing it.
The existing bucket policy allows CloudFront `s3:GetObject` for bucket objects,
restricted by `AWS:SourceArn` to the existing distribution. Policy version is
`2008-10-17`, ID `PolicyForCloudFrontPrivateContent`, statement ID
`AllowCloudFrontServicePrincipal`. Capture its distribution identifier from the
private inventory; bucket_policy.tf now references the managed distribution ARN.
`origin_access_control.tf` declares the inspected OAC with its name supplied by
testing, origin type `s3`, signing behavior `always`, and protocol `sigv4`.
Its description is explicitly empty to preserve the returned configuration
instead of adding the provider's default description. Import and a no-change
plan are confirmed. The
distribution references this resource's ID on its S3 origin; OAC does not
replace the bucket policy granting permission to read objects. Distribution
inventory confirmed both S3/OAC and ALB origins, with HTTP-only transport to ALB.
Behavior inventory confirmed default S3, /api/* ALB (all seven methods), and
/health ALB (GET/HEAD); all are https-only with compression. Their shared policies
are AWS-managed CachingDisabled (all TTLs zero) and AllViewerExceptHostHeader
(all cookies/query strings, all headers except Host). Reference these managed
policies instead of creating copies. Only the default behavior
associates the SPA function, at viewer-request.
`function.tf` describes the inspected function with runtime cloudfront-js-2.0,
empty comment, publish=true, and the exact supplied LIVE code in spa-routing.js.
`chomp(file("${path.module}/spa-routing.js"))` reads that module-local source and
removes its final newline to match the imported code exactly. Its name comes
from testing; import is confirmed. The initial plan showed that newline and
`publish = true` absent from imported state. The code difference is corrected;
the user confirmed only publish remains. Applying that action republishes in AWS,
not just records a default locally. For read-only adoption, a temporary narrow
`ignore_changes = [publish]` now preserves the imported option; the user confirmed
a no-change plan. This is a Terraform update instruction, not AWS LIVE status.
Remove this ignore before managing function changes: with publish unset in state,
an update could otherwise change DEVELOPMENT without publishing to LIVE. Code,
runtime, and other real configuration remain checked. No state was manually edited.
The provider reads DEVELOPMENT code; local state matches the captured LIVE code
after removing the local final newline. The distribution
association references its ARN; the function resource alone does not attach it.
`distribution.tf` now describes the shared frontend/backend distribution;
its import and no-change plan are confirmed. `policies.tf` reads AWS-managed policies by name instead
of creating copies. Testing passes the backend hostname from the load-balancing
module's new `backend_domain_name` output and preserves the existing backend
origin ID. The S3 origin ID/hostname reference the bucket's regional domain name,
OAC references its imported ID, and the default viewer-request association
references the imported function ARN. Preserve ordered /api/* then /health.
All caching stays disabled during adoption.
General settings preserve Enabled, index.html, PriceClass_All, HTTP/2, IPv6,
AWS's default certificate/TLSv1 setting, no aliases/geographic restriction/
custom errors/legacy access logging, existing tags, and the existing WAF ARN
passed from testing. The default certificate needs no custom ACM resource or
ssl_support_method; the provider only records that method for custom certificates.
The OAC origin omits the legacy OAI block, and disabled Origin Shield blocks are
omitted to match the provider's representation. S3's returned read timeout has
no field in the installed provider schema; do not invent one.
`prevent_destroy` guards the distribution during adoption. The WAF connection is
preserved; its web ACL is imported in edge_security with a confirmed no-change plan.
`bucket_policy.tf` preserves the inspected policy using jsonencode: the CloudFront
service principal can GetObject on `${aws_s3_bucket.assets.arn}/*`, only when
AWS:SourceArn equals `aws_cloudfront_distribution.main.arn`. It preserves the
existing Version, Id, and Sid. This single policy resource owns the entire bucket
policy; its import and no-change plan are confirmed. It grants access, while OAC
signs origin requests.

`edge_security/web_acl.tf` describes the inspected CloudFront-scoped WAF web ACL.
Testing supplies its existing name and passes its ARN output to frontend,
replacing the literal ARN while preserving the association. Default action is
Allow, all three AWS-managed group overrides are Count, priorities are 0/1/2,
metrics and request sampling are enabled, description empty, and no tags exist.
The optional description is omitted: this provider rejects an explicitly empty
description, so do not invent text merely to satisfy validation.
The groups are AmazonIpReputationList, CommonRuleSet, and KnownBadInputsRuleSet
(all with the AWSManagedRules prefix). Preserve monitoring mode during adoption;
review enforcement before production. The web ACL has prevent_destroy; its import
and no-change plan are confirmed. AWS owns group contents; no custom rule group
resources are created.
The returned OnSourceDDoSProtectionConfig has no field in installed provider
6.74.0's schema and remains unmanaged; do not invent an argument. Capacity and
other response metadata are computed, not copied as configuration.
GetLoggingConfiguration returned WAFNonexistentItemException, confirming no
customer-managed logging configuration to import. The web ACL exists; the missing
resource here is logging configuration. Metrics/sampling are not full logging.
Do not create a separate WAF web ACL
association resource for CloudFront: distribution.web_acl_id owns that link.
Optional bucket inventory confirmed no lifecycle, CORS, or website configuration
through their NoSuch*Configuration responses. get-bucket-logging returned no
configuration. No Terraform resources are added for these absent optional settings.
Other optional features have not been assumed absent. GitHub OIDC and all
deployment IAM resources declared here are imported, separately from the ECS
execution role. Resume with shared state/locking as described in CLAUDE.md.

Before creating production Terraform, revisit frontend caching as an explicitly
required follow-up. The user deferred this change: preserve current settings
during import. Later change testing Terraform and deploy the reviewed plan to
AWS, together with frontend release upload headers. Use long-lived caching for
hashed JS/CSS assets, keep index.html and config.js fresh, and leave API/health
caching disabled. Verify SPA rewrites, releases, and rollbacks before carrying
this design into production. CloudFront policy and S3 Cache-Control changes
must agree; this improvement has not been implemented.

Service inspection: desired count 1; `FARGATE` strategy with weight 1/base 0;
`LATEST` platform; `REPLICA` scheduling; private backend subnets/SG with no public
IP; backend target group and container `backend:3000`; ECS controller, `ROLLING`
strategy, bake time 0, minimum healthy 100%, maximum 200%; circuit breaker and
rollback enabled; health grace 60 seconds; AZ rebalancing enabled; ECS Exec
disabled; managed ECS tags enabled, propagation `NONE`, and no custom service
tags. No Service Connect, service discovery, or placement rules were returned.
Do not reuse the cluster's tags or set `launch_type` alongside the capacity
strategy. Autoscaling inventory confirmed no scalable target for the service's
DesiredCount dimension. No autoscaling resources are added; desired count
remains managed by Terraform.

Network outputs supply private backend subnets/SG through the testing root. The
load-balancing target ARN output depends on the listener so the group is ALB-
associated before service creation. The IAM role ARN output depends on its
policy attachment and inline policy. The service additionally depends on the
cluster capacity-provider association. These dependencies preserve creation and
reverse destruction order without creating new resources. No explicit service
`iam_role` is set for this `awsvpc` service; ECS uses its service-linked role.

This first restructuring preserves the imported testing settings exactly.
Names, CIDRs, Availability Zones, tags, endpoint placement, and rules are still
the existing testing values. Before using this module for production, introduce
and review explicit module inputs for the settings that differ. Database and
application resources are imported; no production environment is created yet.
The database module describes the existing RDS DB subnet group and PostgreSQL
instance. Subnet IDs and the database security group ID pass from network outputs
through testing's `main.tf` into database inputs. Testing also supplies the ARN
of the existing KMS key; Terraform does not create or manage that key here.
Other database settings still preserve the inspected testing values; introduce
inputs for environment differences before production reuse.

The subnet group and database instance are imported and covered by the latest
confirmed full no-change plan, with the import controls described below.
`instance.tf` deliberately omits password management for this existing database;
a fresh deployment needs a separate credential provisioning design. Its
`prevent_destroy` lifecycle rule blocks Terraform deletion/replacement while the
resource definition remains present. This does not enable AWS deletion protection,
which remains disabled to match the existing instance.

RDS import seeds `skip_final_snapshot = true`; the configuration preserves that
Terraform-only import default while `prevent_destroy` blocks deletion. This is
not an inspected AWS setting or the final production snapshot policy.
`apply_immediately` is an update-request flag that AWS cannot return during
import. A narrow `ignore_changes` entry preserves its unset imported state to
avoid an update just to record the provider default. Revisit that entry before
managing update timing, and explicitly design final-snapshot behavior before
production use. Actual database settings remain checked for drift.

Imported network addresses now start with `module.network.`, for example
`module.network.aws_vpc.testing`. The local state was already migrated with
`terraform state mv`, so no `moved.tf` file is needed for the current setup.
State and its backups remain ignored by Git. Teammates managing this same
infrastructure must use the configured shared remote state rather than maintain
independent copies. Both root migrations are complete; do not repeat them.

After changing module references, run `terraform init` from the testing directory.
Use `terraform validate` to check the configuration and `terraform plan` to
compare it with AWS. With shared state, use a profile authorized for both resource
inspection and S3 state/lock operations, currently resolvane-infrastructure. A configuration
restructuring alone should propose no AWS resource changes.

The testing backend block now selects the created state bucket, object key
testing/terraform.tfstate, Stockholm, SSE-S3 encryption, native S3 lockfile, and
the expected account. It is Terraform core configuration, separate from AWS
provider configuration; its literal values are read before resource evaluation.
No credentials/profile are embedded: backend and provider use the selected
external profile. Preparing the file does not migrate state. Review the settings,
preserve an ignored backup, check the destination is not already in use, and
observe versioning propagation before a deliberate init -migrate-state with the
infrastructure profile. Do not run ordinary init/reconfigure/force-copy to bypass
review. After migration, verify the state resource identities and a fresh plan.
The native lock uses testing/terraform.tfstate.tflock; backend permissions need
read/write on state and read/write/delete on the lock, even for read-only app
plans with locking. Testing's migration and a subsequent plan have completed;
do not repeat that migration. The plan showed only the caller identity output
changing, not AWS resources. IAM reads were missing from the infrastructure
permission set initially; after guidance to attach IAMReadOnlyAccess, the user
reported a successful plan. Bootstrap/backend.tf uses the same bucket at
bootstrap/terraform.tfstate; the user checked the empty destination, preserved
a backup, migrated its state, and confirmed a No changes plan. Both local backend
metadata files confirm S3/native locking. Never use the same key for these two
independent states. Old local state files/backups are recovery copies; active
infrastructure state is remote. .terraform/terraform.tfstate is backend metadata.
