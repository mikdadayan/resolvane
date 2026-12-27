resource "aws_iam_role_policy" "github_terraform_apply_application" {
  name = "ManageTestingTerraformApplication"
  role = aws_iam_role.github_terraform_apply.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ManageTestingCluster"
        Effect = "Allow"
        Action = [
          "ecs:CreateCluster",
          "ecs:UpdateCluster",
          "ecs:UpdateClusterSettings",
          "ecs:PutClusterCapacityProviders",
          "ecs:DeleteCluster",
        ]
        Resource = var.backend_cluster_arn
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.region }
        }
      },
      {
        Sid    = "ManageTestingBackendService"
        Effect = "Allow"
        Action = [
          "ecs:CreateService",
          "ecs:UpdateService",
          "ecs:DeleteService",
        ]
        Resource = var.backend_service_arn
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.region }
        }
      },
      {
        Sid      = "RegisterTestingTaskDefinition"
        Effect   = "Allow"
        Action   = "ecs:RegisterTaskDefinition"
        Resource = "${var.backend_task_definition_family_arn}:*"
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.region }
        }
      },
      {
        Sid    = "TagTestingApplicationResources"
        Effect = "Allow"
        Action = ["ecs:TagResource", "ecs:UntagResource"]
        Resource = [
          var.backend_cluster_arn,
          var.backend_service_arn,
          "${var.backend_task_definition_family_arn}:*",
        ]
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.region }
        }
      },
      {
        Sid      = "PassTestingExecutionRoleToECS"
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = aws_iam_role.task_execution.arn
        Condition = {
          StringEquals = { "iam:PassedToService" = "ecs-tasks.amazonaws.com" }
        }
      },
    ]
  })
}
