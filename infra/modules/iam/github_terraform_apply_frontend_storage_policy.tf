resource "aws_iam_policy" "github_terraform_apply_frontend_storage" {
  name        = "ResolvaneTestingTerraformFrontendStorage"
  path        = "/"
  description = "Terraform administration of frontend S3 bucket configuration; release workflows own file uploads."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "ManageTestingFrontendBucketConfiguration"
      Effect = "Allow"
      Action = [
        "s3:CreateBucket",
        "s3:DeleteBucket",
        "s3:PutBucketVersioning",
        "s3:PutEncryptionConfiguration",
        "s3:PutBucketPublicAccessBlock",
        "s3:PutBucketOwnershipControls",
        "s3:PutBucketPolicy",
        "s3:DeleteBucketPolicy",
        "s3:PutBucketTagging",
      ]
      Resource = var.frontend_bucket_arn
      Condition = {
        StringEquals = { "aws:RequestedRegion" = var.region }
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "github_terraform_apply_frontend_storage" {
  role       = aws_iam_role.github_terraform_apply.name
  policy_arn = aws_iam_policy.github_terraform_apply_frontend_storage.arn
}
