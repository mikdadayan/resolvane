output "bucket_arn" {
  description = "Frontend S3 bucket ARN for scoped deployment permissions."
  value       = aws_s3_bucket.assets.arn
}

output "distribution_arn" {
  description = "CloudFront distribution ARN for scoped deployment permissions."
  value       = aws_cloudfront_distribution.main.arn
}

output "distribution_name_tag" {
  description = "Existing distribution Name tag used by Terraform's creation permission."
  value       = var.distribution_tags["Name"]
}

output "origin_access_control_id" {
  description = "Frontend OAC ID for Terraform's scoped permission policy."
  value       = aws_cloudfront_origin_access_control.assets.id
}

output "function_arn" {
  description = "SPA-routing function ARN for Terraform's scoped permission policy."
  value       = aws_cloudfront_function.spa_routing.arn
}

output "deployment" {
  description = "Non-secret identifiers for frontend uploads and shared public routing."
  value = {
    bucket_name = aws_s3_bucket.assets.id
    public_url  = "https://${aws_cloudfront_distribution.main.domain_name}"
  }
}
