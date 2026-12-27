resource "aws_iam_policy" "github_terraform_apply_cloudfront" {
  name        = "ResolvaneTestingTerraformCloudFront"
  path        = "/"
  description = "Terraform administration of shared CloudFront frontend delivery and backend routing, including OAC and SPA function."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ManageExistingTestingDistribution"
        Effect = "Allow"
        Action = [
          "cloudfront:UpdateDistribution",
          "cloudfront:DeleteDistribution",
          "cloudfront:AssociateDistributionWebACL",
          "cloudfront:DisassociateDistributionWebACL",
          "cloudfront:TagResource",
          "cloudfront:UntagResource",
        ]
        Resource = var.cloudfront_distribution_arn
      },
      {
        Sid      = "CreateTaggedTestingDistribution"
        Effect   = "Allow"
        Action   = "cloudfront:CreateDistribution"
        Resource = "*"
        Condition = {
          StringEquals = { "aws:RequestTag/Name" = var.cloudfront_distribution_name_tag }
        }
      },
      {
        Sid      = "TagNewTestingDistribution"
        Effect   = "Allow"
        Action   = "cloudfront:TagResource"
        Resource = "arn:aws:cloudfront::${var.account_id}:distribution/*"
        Condition = {
          StringEquals = { "aws:RequestTag/Name" = var.cloudfront_distribution_name_tag }
        }
      },
      {
        Sid    = "CreateCloudFrontSupportingResources"
        Effect = "Allow"
        # AWS does not support resource-level scope for these creation actions.
        # No condition key is available to restrict their requested names.
        Action = [
          "cloudfront:CreateFunction",
          "cloudfront:CreateOriginAccessControl",
        ]
        Resource = "*"
      },
      {
        Sid    = "ManageExistingTestingOriginAccessControl"
        Effect = "Allow"
        Action = [
          "cloudfront:UpdateOriginAccessControl",
          "cloudfront:DeleteOriginAccessControl",
        ]
        Resource = "arn:aws:cloudfront::${var.account_id}:origin-access-control/${var.cloudfront_origin_access_control_id}"
      },
      {
        Sid    = "ManageTestingSPARoutingFunction"
        Effect = "Allow"
        Action = [
          "cloudfront:UpdateFunction",
          "cloudfront:PublishFunction",
          "cloudfront:DeleteFunction",
          "cloudfront:TagResource",
          "cloudfront:UntagResource",
        ]
        Resource = var.cloudfront_function_arn
      },
    ]
  })
}

resource "aws_iam_role_policy_attachment" "github_terraform_apply_cloudfront" {
  role       = aws_iam_role.github_terraform_apply.name
  policy_arn = aws_iam_policy.github_terraform_apply_cloudfront.arn
}
