variable "execution_role_name" {
  description = "Name of the existing ECS task execution role."
  type        = string
}

variable "account_id" {
  description = "AWS account allowed to originate ECS task role assumptions."
  type        = string
}

variable "region" {
  description = "AWS Region allowed by the ECS task execution role trust policy."
  type        = string
}

variable "backend_secret_arn" {
  description = "ARN of the existing backend secret that ECS may read at task startup."
  type        = string
}

variable "github_oidc_thumbprints" {
  description = "Existing certificate thumbprints recorded on the GitHub IAM OIDC provider."
  type        = list(string)
}

variable "github_oidc_tags" {
  description = "Existing tags on the GitHub IAM OIDC provider."
  type        = map(string)
}

variable "github_deploy_role_name" {
  description = "Name of the existing GitHub Actions deployment role."
  type        = string
}

variable "github_deploy_subject" {
  description = "Exact existing GitHub OIDC subject allowed by the deployment role trust policy."
  type        = string
}

variable "github_terraform_plan_role_name" {
  description = "Name of the dedicated GitHub Actions Terraform plan role."
  type        = string
}

variable "github_terraform_plan_subject" {
  description = "Exact GitHub OIDC subject allowed to assume the Terraform plan role."
  type        = string
}

variable "terraform_state_lock_arn" {
  description = "Exact testing S3 lock-object ARN; the plan role may manage this lock but not write state."
  type        = string
}

variable "terraform_plan_artifacts_arn" {
  description = "S3 object ARN pattern for private testing plan uploads, separate from state and lock keys."
  type        = string
}

variable "backend_repository_arn" {
  description = "Backend ECR repository ARN that GitHub Actions may push images to."
  type        = string
}

variable "backend_cluster_arn" {
  description = "ECS cluster ARN in which GitHub Actions may run migration tasks."
  type        = string
}

variable "backend_service_arn" {
  description = "Backend ECS service ARN that GitHub Actions may update."
  type        = string
}

variable "backend_task_definition_family_arn" {
  description = "Backend task-definition ARN without revision, for scoped migration permissions."
  type        = string
}

variable "frontend_bucket_arn" {
  description = "Frontend S3 bucket ARN that GitHub Actions may deploy files to."
  type        = string
}

variable "frontend_distribution_arn" {
  description = "CloudFront distribution ARN on which GitHub Actions may manage invalidations."
  type        = string
}
