resource "aws_iam_role_policy" "github_frontend_deploy" {
  name = "DeployResolvaneTestingFrontend"
  role = aws_iam_role.github_deploy.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListFrontendBucket"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = var.frontend_bucket_arn
      },
      {
        Sid    = "DeployFrontendFiles"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
        ]
        Resource = "${var.frontend_bucket_arn}/*"
      },
      {
        Sid    = "RefreshFrontendCache"
        Effect = "Allow"
        Action = [
          "cloudfront:CreateInvalidation",
          "cloudfront:GetInvalidation",
        ]
        Resource = var.cloudfront_distribution_arn
      },
    ]
  })
}
