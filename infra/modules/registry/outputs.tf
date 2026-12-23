output "backend_repository_arn" {
  description = "Backend ECR repository ARN for scoped deployment permissions."
  value       = aws_ecr_repository.backend.arn
}
