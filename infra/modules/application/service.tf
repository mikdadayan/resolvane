resource "aws_ecs_service" "backend" {
  name            = var.service_name
  cluster         = aws_ecs_cluster.main.arn
  task_definition = aws_ecs_task_definition.backend.arn
  desired_count   = var.desired_task_count

  platform_version                  = "LATEST"
  scheduling_strategy               = "REPLICA"
  availability_zone_rebalancing     = "ENABLED"
  enable_execute_command            = false
  enable_ecs_managed_tags           = true
  propagate_tags                    = "NONE"
  health_check_grace_period_seconds = 60

  # Capacity-provider strategy replaces launch_type for this service.
  capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
    base              = 0
  }

  deployment_controller {
    type = "ECS"
  }

  deployment_configuration {
    strategy             = "ROLLING"
    bake_time_in_minutes = "0"
  }

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = var.backend_subnet_ids
    security_groups  = [var.backend_security_group_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.backend_target_group_arn
    container_name   = "backend"
    container_port   = 3000
  }

  # No custom service tags; managed ECS tags are enabled independently.
  # GitHub releases own the deployed revision. Preserve that selection on updates.
  lifecycle {
    ignore_changes = [task_definition]
  }

  depends_on = [aws_ecs_cluster_capacity_providers.main]
}
