resource "aws_iam_role_policy" "github_terraform_apply_database" {
  name = "ManageTestingTerraformDatabase"
  role = aws_iam_role.github_terraform_apply.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ConfigureTestingDatabase"
        Effect = "Allow"
        Action = ["rds:CreateDBInstance", "rds:ModifyDBInstance"]
        # RDS also authorizes the groups referenced by instance requests.
        Resource = [
          var.database_instance_arn,
          var.database_subnet_group_arn,
          "arn:aws:rds:${var.region}:${var.account_id}:pg:${var.database_parameter_group_name}",
          "arn:aws:rds:${var.region}:${var.account_id}:og:${var.database_option_group_name}",
        ]
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.region }
        }
      },
      {
        Sid      = "DeleteTestingDatabase"
        Effect   = "Allow"
        Action   = "rds:DeleteDBInstance"
        Resource = var.database_instance_arn
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.region }
        }
      },
      {
        Sid    = "ManageTestingDatabaseSubnets"
        Effect = "Allow"
        Action = [
          "rds:CreateDBSubnetGroup",
          "rds:ModifyDBSubnetGroup",
          "rds:DeleteDBSubnetGroup",
        ]
        Resource = var.database_subnet_group_arn
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.region }
        }
      },
      {
        Sid      = "TagTestingDatabaseResources"
        Effect   = "Allow"
        Action   = ["rds:AddTagsToResource", "rds:RemoveTagsFromResource"]
        Resource = [var.database_instance_arn, var.database_subnet_group_arn]
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.region }
        }
      },
      {
        Sid      = "AuthorizeRDSUseOfExistingKey"
        Effect   = "Allow"
        Action   = "kms:CreateGrant"
        Resource = var.database_kms_key_arn
        Condition = {
          StringEquals = { "kms:ViaService" = "rds.${var.region}.amazonaws.com" }
          Bool         = { "kms:GrantIsForAWSResource" = "true" }
        }
      },
    ]
  })
}
