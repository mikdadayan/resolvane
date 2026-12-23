output "backend_log_group_name" {
  description = "Name of the backend log group, for use by container logging."
  value       = aws_cloudwatch_log_group.backend.name
}
