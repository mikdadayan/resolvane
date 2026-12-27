module "network" {
  source = "../../modules/network"
}

module "registry" {
  source = "../../modules/registry"

  repository_name = "resolvane/backend"
}

module "configuration" {
  source = "../../modules/configuration"

  backend_secret_name = "resolvane/testing/backend"
}

module "iam" {
  source = "../../modules/iam"

  execution_role_name           = "ECRresolvane-testing-task-execution"
  application_role_boundary_arn = "arn:aws:iam::808291452215:policy/ResolvaneApplicationRoleBoundary"
  account_id                    = data.aws_caller_identity.current.account_id
  region                        = "eu-north-1"
  backend_secret_arn            = module.configuration.backend_secret_arn
  backend_secret_name           = module.configuration.backend_secret_name
  backend_log_group_name        = module.observability.backend_log_group_name

  github_oidc_thumbprints = ["ab9d0263244dd0326eb67015705a667e79cfe998"]
  github_oidc_tags = {
    Name = "github-actions-oidc"
  }

  github_deploy_role_name          = "github-resolvane-testing-deploy"
  github_deploy_subject            = "repo:mikdadayan@64751116/resolvane@1305791914:environment:testing"
  github_terraform_plan_role_name  = "github-resolvane-testing-terraform-plan"
  github_terraform_plan_subject    = "repo:mikdadayan@64751116/resolvane@1305791914:environment:testing"
  github_terraform_apply_role_name = "github-resolvane-testing-terraform-apply"
  github_terraform_apply_subject   = "repo:mikdadayan@64751116/resolvane@1305791914:environment:terraform-testing-apply"
  # Match this root's backend.tf state key, with Terraform's .tflock suffix.
  terraform_state_arn                 = "arn:aws:s3:::resolvane-terraform-state-808291452215/testing/terraform.tfstate"
  terraform_state_lock_arn            = "arn:aws:s3:::resolvane-terraform-state-808291452215/testing/terraform.tfstate.tflock"
  terraform_plan_artifacts_arn        = "arn:aws:s3:::resolvane-terraform-state-808291452215/plans/testing/*"
  backend_repository_arn              = module.registry.backend_repository_arn
  database_instance_arn               = module.database.instance_arn
  database_subnet_group_arn           = module.database.subnet_group_arn
  database_parameter_group_name       = module.database.parameter_group_name
  database_option_group_name          = module.database.option_group_name
  database_kms_key_arn                = module.database.kms_key_arn
  backend_alb_name                    = module.load_balancing.backend_alb_name
  backend_target_group_name           = module.load_balancing.backend_target_group_name
  backend_cluster_arn                 = module.application.backend_cluster_arn
  backend_service_arn                 = module.application.backend_service_arn
  backend_task_definition_family_arn  = module.application.backend_task_definition_family_arn
  frontend_bucket_arn                 = module.frontend.bucket_arn
  cloudfront_distribution_arn         = module.frontend.distribution_arn
  cloudfront_distribution_name_tag    = module.frontend.distribution_name_tag
  cloudfront_origin_access_control_id = module.frontend.origin_access_control_id
  cloudfront_function_arn             = module.frontend.function_arn
  cloudfront_web_acl_name             = module.edge_security.web_acl_name
}

module "database" {
  source = "../../modules/database"

  subnet_ids        = module.network.database_subnet_ids
  security_group_id = module.network.database_security_group_id
  kms_key_arn       = "arn:aws:kms:eu-north-1:808291452215:key/1555db87-8eb0-4083-9f85-8a8ab39bc929"
}

module "observability" {
  source = "../../modules/observability"

  backend_log_group_name     = "/ecs/resolvane-backend-testing"
  backend_log_retention_days = 7
}

module "edge_security" {
  source = "../../modules/edge_security"

  providers = {
    aws = aws.us_east_1
  }

  web_acl_name = "CreatedByCloudFront-97e281a1"
}

module "frontend" {
  source = "../../modules/frontend"

  bucket_name                = "resolvane-testing-frontend-808291452215"
  origin_access_control_name = "resolvane-testing-frontend-oac"
  spa_routing_function_name  = "resolvane-testing-spa-routing-fn"
  backend_domain_name        = module.load_balancing.backend_domain_name
  backend_origin_id          = "resolvane-testing-alb-621067697.eu-north-1.elb.amazonaws.com-mwo13156if1"
  web_acl_arn                = module.edge_security.web_acl_arn
  distribution_tags = {
    Name = "resolvane-testing-backend"
  }
}

module "load_balancing" {
  source = "../../modules/load_balancing"

  alb_name          = "resolvane-testing-alb"
  target_group_name = "resolvane-testing-backend-tg"
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  security_group_id = module.network.alb_security_group_id
  tags = {
    Project     = "resolvane"
    Environment = "testing"
    ManagedBy   = "manual"
  }
}

module "application" {
  source = "../../modules/application"

  cluster_name       = "resolvane-testing"
  capacity_providers = ["FARGATE", "FARGATE_SPOT"]

  service_name              = "resolvane-backend-testing-service"
  desired_task_count        = 1
  backend_subnet_ids        = module.network.backend_subnet_ids
  backend_security_group_id = module.network.backend_security_group_id
  backend_target_group_arn  = module.load_balancing.backend_target_group_arn

  task_family            = "resolvane-backend-testing"
  backend_image          = "808291452215.dkr.ecr.eu-north-1.amazonaws.com/resolvane/backend@sha256:ea5d489d54d368667b4c79239a0cd7f80ed10a6374e075c8b486ba7536c1fc76"
  execution_role_arn     = module.iam.task_execution_role_arn
  backend_log_group_name = module.observability.backend_log_group_name
  aws_region             = "eu-north-1"
  backend_secret_arn     = module.configuration.backend_secret_arn
  backend_environment = [
    {
      name  = "RESEND_FROM_EMAIL"
      value = "Ticket Support <onboarding@resend.dev>"
    },
    {
      name  = "RESEND_RECEIVING_DOMAIN"
      value = "geiambue.resend.app"
    },
    {
      name  = "SENTRY_ENVIRONMENT"
      value = "testing"
    },
    {
      name  = "BETTER_AUTH_TRUSTED_ORIGINS"
      value = "https://dlzcrb9nbso51.cloudfront.net"
    },
    {
      name  = "BETTER_AUTH_URL"
      value = "https://dlzcrb9nbso51.cloudfront.net"
    }
  ]

  tags = {
    Project     = "resolvane"
    Environment = "testing"
  }
}
