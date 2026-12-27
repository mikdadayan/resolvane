resource "aws_iam_policy" "github_terraform_apply_waf" {
  name        = "ResolvaneTestingTerraformWAF"
  path        = "/"
  description = "Terraform administration of the named testing CloudFront-scoped WAF web ACL."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "ManageNamedTestingCloudFrontWebACL"
      Effect = "Allow"
      Action = [
        "wafv2:CreateWebACL",
        "wafv2:UpdateWebACL",
        "wafv2:DeleteWebACL",
        "wafv2:TagResource",
        "wafv2:UntagResource",
      ]
      # CloudFront-scoped WAF uses us-east-1, regardless of the ALB/S3 Region.
      Resource = "arn:aws:wafv2:us-east-1:${var.account_id}:global/webacl/${var.cloudfront_web_acl_name}/*"
      Condition = {
        StringEquals = { "aws:RequestedRegion" = "us-east-1" }
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "github_terraform_apply_waf" {
  role       = aws_iam_role.github_terraform_apply.name
  policy_arn = aws_iam_policy.github_terraform_apply_waf.arn
}
