output "backend_secret_arn" {
  description = "ARN of the existing backend secret, for IAM and task-definition references."
  value       = aws_secretsmanager_secret.backend.arn
}

output "backend_secret_name" {
  description = "Backend secret name for IAM creation permissions without hardcoding its generated suffix."
  value       = aws_secretsmanager_secret.backend.name
}
