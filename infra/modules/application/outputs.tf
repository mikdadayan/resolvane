output "backend_cluster_arn" {
  description = "ECS cluster ARN for scoped deployment permissions."
  value       = aws_ecs_cluster.main.arn
}

output "backend_service_arn" {
  description = "Backend ECS service ARN for scoped deployment permissions."
  value       = aws_ecs_service.backend.id
}

output "backend_task_definition_family_arn" {
  description = "Backend task-definition ARN without a revision suffix."
  value       = aws_ecs_task_definition.backend.arn_without_revision
}

output "deployment" {
  description = "Non-secret identifiers needed to deploy the backend."
  value = {
    cluster_name   = aws_ecs_cluster.main.name
    service_name   = aws_ecs_service.backend.name
    task_family    = aws_ecs_task_definition.backend.family
    container_name = "backend"
  }
}
