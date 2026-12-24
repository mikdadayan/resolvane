# Terraform state bootstrap

This is a separate Terraform root, intended to create the private state-storage
bucket for the existing testing environment. Run its commands from infra/bootstrap,
not from infra/environments/testing. Read ../CLAUDE.md for agent instructions.

Current step: the user applied the reviewed saved plan with the infrastructure
SSO profile and reported 6 added, 0 changed, 0 destroyed. The bucket and its five
settings were created; the provisioning checkpoint confirmed six state entries.
The user confirmed a fresh no-change plan. Testing's state migration to S3 and a
subsequent locked plan completed, with only the caller_arn output changing and no
AWS resource changes. This bootstrap root has also migrated to the same bucket
under bootstrap/terraform.tfstate, separate from testing's key. The user checked
the empty destination, preserved an ignored local backup, migrated the state,
and confirmed a post-migration No changes plan. Both roots now use S3/native
locking. The user ran the migrations; the agent inspected local backend metadata.

Local initialization using the copied lock file, formatting, and validation have
passed. The user ran AWS plans/apply; the agent ran local checks only.
The saved bootstrap.tfplan was applied; do not reuse it for future changes.

- versions.tf declares the same Terraform/provider constraints as testing.
- backend.tf selects existing S3 storage; it does not create a bucket. Its
  bootstrap/terraform.tfstate key must differ from testing/terraform.tfstate.
  Native locking creates a temporary bootstrap/terraform.tfstate.tflock object.
- .terraform.lock.hcl preserves the provider version already selected by testing.
- providers.tf uses Stockholm and restricts the provider to the testing account.
  Authentication comes from the external AWS profile/SSO session.
- state_bucket.tf manages aws_s3_bucket.terraform_state with the account-suffixed
  name successfully created by the user. force_destroy=false prevents Terraform from emptying the bucket
  automatically when deleting it; prevent_destroy rejects destruction/replacement
  plans while that lifecycle rule remains in configuration. These are Terraform
  controls, not S3 Object Lock or IAM denial rules.
- This root uses its own S3 state and native lock, and retains an ignored local
  .terraform directory for backend metadata/providers. Old local state/backups
  are recovery copies. It does not load or change the application's separate
  70-resource state. Do not repeat the completed backend migration.
- state_bucket_versioning.tf references aws_s3_bucket.terraform_state.id and
  enables versioning. This is a second Terraform resource configuring the same
  bucket, not a second bucket. Previous state-object versions provide a recovery
  option; no lifecycle expiration of those versions is configured.
- state_bucket_public_access.tf references the same bucket ID and explicitly
  enables all four Block Public Access flags. This does not grant access to
  operators/CI; their scoped IAM permissions are separate.
- state_bucket_encryption.tf references the same bucket ID and explicitly
  manages default SSE-S3 encryption (AES256). S3 owns key management and performs
  encryption/decryption; no separate KMS key or KMS permissions are introduced.
  This manages encryption at rest, not HTTPS transport. No bucket-key setting is
  added because S3 Bucket Keys are an SSE-KMS feature, not an SSE-S3 requirement.
- state_bucket_ownership.tf references the same bucket ID and explicitly manages
  BucketOwnerEnforced, S3's default for new buckets. The bucket's account owns
  uploaded objects, ACLs are disabled, and access uses IAM/bucket policies.
- state_bucket_policy.tf owns the bucket's single policy. It denies all S3
  actions on bucket/objects when SecureTransport=false and the caller is not
  an AWS service principal. The AWS-service exception follows AWS guidance for
  redacted service-to-service network context; it does not grant service access.
  This policy is a restriction, not a grant. Operator/CI IAM permissions remain
  separate. S3 already provides HTTPS/certificates; no certificate is created.

Before the first state upload/migration, confirm versioning is enabled and allow
for AWS's recommended propagation interval after first enabling it (currently
15 minutes). Bucket creation/versioning and the first state upload are separate
operations; no aws_s3_object is used to manage the application's state file.

The user configured resolvane-infrastructure with the existing SSO session and
infrastructure permission set and successfully provisioned the bucket. Keep
resolvane-readonly for inspection. Access to remote state and lock objects needs
appropriate permissions even when AWS application resources are read-only.
Bootstrap state is shared in S3; dedicated CI/bootstrap execution permissions and
reviewed workflows remain to be implemented. The existing application deployment
role is separate from the future Terraform automation role.
