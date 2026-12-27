resource "aws_iam_role_policy_attachment" "github_terraform_apply_readonly" {
  role       = aws_iam_role.github_terraform_apply.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

resource "aws_iam_role_policy" "github_terraform_apply_state" {
  name = "ManageTestingTerraformState"
  role = aws_iam_role.github_terraform_apply.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ReadAndWriteTestingState"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
        ]
        Resource = var.terraform_state_arn
      },
      {
        Sid    = "ManageTestingStateLock"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
        ]
        Resource = var.terraform_state_lock_arn
      },
    ]
  })
}
