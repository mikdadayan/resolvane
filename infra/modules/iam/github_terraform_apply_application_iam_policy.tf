resource "aws_iam_policy" "github_terraform_apply_application_iam" {
  name        = "ResolvaneTestingTerraformApplicationIAM"
  path        = "/"
  description = "Terraform administration of bounded application roles, excluding automation identities and their policies."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "CreateApplicationRolesWithRequiredBoundary"
        Effect = "Allow"
        Action = ["iam:CreateRole", "iam:PutRolePermissionsBoundary"]
        Resource = [
          aws_iam_role.task_execution.arn,
          "arn:aws:iam::${var.account_id}:role/resolvane/*",
        ]
        Condition = {
          ArnEquals = { "iam:PermissionsBoundary" = var.application_role_boundary_arn }
        }
      },
      {
        Sid    = "ManageBoundedApplicationRoles"
        Effect = "Allow"
        Action = [
          "iam:UpdateRole",
          "iam:UpdateAssumeRolePolicy",
          "iam:DeleteRole",
          "iam:PutRolePolicy",
          "iam:DeleteRolePolicy",
          "iam:AttachRolePolicy",
          "iam:DetachRolePolicy",
        ]
        Resource = [
          aws_iam_role.task_execution.arn,
          "arn:aws:iam::${var.account_id}:role/resolvane/*",
        ]
        Condition = {
          ArnEquals = { "iam:PermissionsBoundary" = var.application_role_boundary_arn }
        }
      },
      {
        Sid    = "TagApprovedApplicationRoles"
        Effect = "Allow"
        # TagRole/UntagRole do not support the iam:PermissionsBoundary condition.
        # Tagging alone grants no policy or trust-management authority.
        Action = ["iam:TagRole", "iam:UntagRole"]
        Resource = [
          aws_iam_role.task_execution.arn,
          "arn:aws:iam::${var.account_id}:role/resolvane/*",
        ]
      },
      {
        Sid    = "PreventApplicationBoundaryRemoval"
        Effect = "Deny"
        Action = "iam:DeleteRolePermissionsBoundary"
        Resource = [
          aws_iam_role.task_execution.arn,
          "arn:aws:iam::${var.account_id}:role/resolvane/*",
        ]
      },
      {
        Sid    = "PreventDifferentApplicationBoundary"
        Effect = "Deny"
        Action = "iam:PutRolePermissionsBoundary"
        Resource = [
          aws_iam_role.task_execution.arn,
          "arn:aws:iam::${var.account_id}:role/resolvane/*",
        ]
        Condition = {
          ArnNotEquals = { "iam:PermissionsBoundary" = var.application_role_boundary_arn }
        }
      },
      {
        Sid    = "ProtectAutomationIdentitiesAndBoundary"
        Effect = "Deny"
        # Preserve read-only inspection; other operations on these resources
        # remain administrative work for the local bootstrap identity.
        NotAction = ["iam:Get*", "iam:List*"]
        Resource = [
          aws_iam_role.github_deploy.arn,
          aws_iam_role.github_terraform_plan.arn,
          aws_iam_role.github_terraform_apply.arn,
          aws_iam_openid_connect_provider.github.arn,
          var.application_role_boundary_arn,
          "arn:aws:iam::${var.account_id}:policy/ResolvaneTestingTerraform*",
        ]
      },
    ]
  })
}

resource "aws_iam_role_policy_attachment" "github_terraform_apply_application_iam" {
  role       = aws_iam_role.github_terraform_apply.name
  policy_arn = aws_iam_policy.github_terraform_apply_application_iam.arn
}
