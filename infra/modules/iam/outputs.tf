output "task_execution_role_arn" {
  description = "ARN of the ECS execution role, for use by the task definition."
  value       = aws_iam_role.task_execution.arn

  # Ensure execution permissions are attached before dependent tasks/services start.
  depends_on = [
    aws_iam_role_policy_attachment.task_execution,
    aws_iam_role_policy.read_backend_secret,
  ]
}
