resource "aws_iam_role" "github_terraform_apply" {
  name                 = var.github_terraform_apply_role_name
  path                 = "/"
  max_session_duration = 3600

  # Trust selects who may assume this role; permissions are added separately.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = aws_iam_openid_connect_provider.github.arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:sub" = var.github_terraform_apply_subject
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
        }
      }
    }]
  })

  lifecycle {
    prevent_destroy = true
  }
}
