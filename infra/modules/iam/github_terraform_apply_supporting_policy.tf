resource "aws_iam_policy" "github_terraform_apply_supporting" {
  name        = "ResolvaneTestingTerraformSupporting"
  path        = "/"
  description = "Terraform administration of the testing ECR repository, backend log group and named secret configuration."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ManageTestingBackendRepositoryConfiguration"
        Effect = "Allow"
        Action = [
          "ecr:CreateRepository",
          "ecr:DeleteRepository",
          "ecr:PutImageTagMutability",
          "ecr:PutImageScanningConfiguration",
          "ecr:TagResource",
          "ecr:UntagResource",
        ]
        Resource = var.backend_repository_arn
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.region }
        }
      },
      {
        Sid    = "ManageTestingBackendLogGroup"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:DeleteLogGroup",
          "logs:PutRetentionPolicy",
          "logs:DeleteRetentionPolicy",
          "logs:TagResource",
          "logs:UntagResource",
          "logs:TagLogGroup",
          "logs:UntagLogGroup",
        ]
        # TagResource uses the bare group ARN; older operations use :*.
        Resource = [
          "arn:aws:logs:${var.region}:${var.account_id}:log-group:${var.backend_log_group_name}",
          "arn:aws:logs:${var.region}:${var.account_id}:log-group:${var.backend_log_group_name}:*",
        ]
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.region }
        }
      },
      {
        Sid    = "ManageNamedTestingBackendSecret"
        Effect = "Allow"
        # Terraform declares no secret-value versions. However, AWS UpdateSecret
        # can also write values; this grant is not a field-level metadata boundary.
        Action = [
          "secretsmanager:CreateSecret",
          "secretsmanager:UpdateSecret",
          "secretsmanager:DeleteSecret",
          "secretsmanager:RestoreSecret",
          "secretsmanager:TagResource",
          "secretsmanager:UntagResource",
        ]
        # AWS appends six random characters when creating this named secret.
        Resource = "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:${var.backend_secret_name}-??????"
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.region }
        }
      },
    ]
  })
}

resource "aws_iam_role_policy_attachment" "github_terraform_apply_supporting" {
  role       = aws_iam_role.github_terraform_apply.name
  policy_arn = aws_iam_policy.github_terraform_apply_supporting.arn
}
