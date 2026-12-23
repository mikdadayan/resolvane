output "web_acl_arn" {
  description = "WAF web ACL ARN for the CloudFront distribution association."
  value       = aws_wafv2_web_acl.main.arn
}
