output "backend_repository_arn" {
  description = "Backend ECR repository ARN for scoped deployment permissions."
  value       = aws_ecr_repository.backend.arn
}

output "repository_url" {
  description = "Backend repository URL for immutable release image references."
  value       = aws_ecr_repository.backend.repository_url
}
