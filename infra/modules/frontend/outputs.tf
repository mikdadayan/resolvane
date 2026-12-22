output "bucket_arn" {
  description = "Frontend S3 bucket ARN for scoped deployment permissions."
  value       = aws_s3_bucket.assets.arn
}

output "distribution_arn" {
  description = "CloudFront distribution ARN for scoped deployment permissions."
  value       = aws_cloudfront_distribution.main.arn
}
