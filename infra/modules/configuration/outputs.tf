output "backend_secret_arn" {
  description = "ARN of the existing backend secret, for IAM and task-definition references."
  value       = aws_secretsmanager_secret.backend.arn
}
