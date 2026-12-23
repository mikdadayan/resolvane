resource "aws_iam_role_policy" "github_ecs_deploy" {
  name = "DeployResolvaneTestingECS"
  role = aws_iam_role.github_deploy.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ManageTaskDefinitions"
        Effect = "Allow"
        Action = [
          "ecs:DescribeTaskDefinition",
          "ecs:RegisterTaskDefinition",
        ]
        Resource = "*"
      },
      {
        Sid    = "DeployTestingService"
        Effect = "Allow"
        Action = [
          "ecs:DescribeServices",
          "ecs:UpdateService",
        ]
        Resource = var.backend_service_arn
      },
      {
        Sid      = "RunTestingMigrations"
        Effect   = "Allow"
        Action   = "ecs:RunTask"
        Resource = "${var.backend_task_definition_family_arn}:*"
        Condition = {
          ArnEquals = {
            "ecs:cluster" = var.backend_cluster_arn
          }
        }
      },
      {
        Sid    = "InspectTestingTasks"
        Effect = "Allow"
        Action = "ecs:DescribeTasks"
        # Convert the cluster ARN into the matching task ARN prefix.
        Resource = "${replace(var.backend_cluster_arn, ":cluster/", ":task/")}/*"
      },
      {
        Sid      = "PassTestingExecutionRole"
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = aws_iam_role.task_execution.arn
        Condition = {
          StringEquals = {
            "iam:PassedToService" = "ecs-tasks.amazonaws.com"
          }
        }
      },
    ]
  })
}
