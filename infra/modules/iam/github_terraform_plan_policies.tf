resource "aws_iam_role_policy_attachment" "github_terraform_plan_readonly" {
  role       = aws_iam_role.github_terraform_plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

resource "aws_iam_role_policy" "github_terraform_plan_lock" {
  name = "ManageTestingTerraformStateLock"
  role = aws_iam_role.github_terraform_plan.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "ManageTestingStateLock"
      Effect = "Allow"
      Action = [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject",
      ]
      Resource = var.terraform_state_lock_arn
    }]
  })
}

resource "aws_iam_role_policy" "github_terraform_plan_artifacts" {
  name = "StoreTestingTerraformPlans"
  role = aws_iam_role.github_terraform_plan.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "StoreTestingPlans"
      Effect   = "Allow"
      Action   = "s3:PutObject"
      Resource = var.terraform_plan_artifacts_arn
    }]
  })
}
