output "account_id" {
  value = data.aws_caller_identity.current.account_id
}

# The current caller ARN is diagnostic, not a persistent deployment setting.
# Persisting per-run role-session ARNs would produce changes on every CI plan.
output "deployment" {
  description = "Selected non-secret testing settings passed to deployment workflows."
  value = {
    account_id                 = data.aws_caller_identity.current.account_id
    region                     = "eu-north-1"
    backend                    = module.application.deployment
    backend_subnet_ids         = module.network.backend_subnet_ids
    backend_security_group_ids = [module.network.backend_security_group_id]
    backend_repository_url     = module.registry.repository_url
    frontend                   = module.frontend.deployment
  }
}
