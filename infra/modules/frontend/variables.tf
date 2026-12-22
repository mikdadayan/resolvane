variable "bucket_name" {
  description = "Name of the existing S3 bucket that stores frontend release files."
  type        = string
}

variable "origin_access_control_name" {
  description = "Name of the existing CloudFront origin access control for the frontend bucket."
  type        = string
}

variable "spa_routing_function_name" {
  description = "Name of the existing CloudFront Function that rewrites frontend routes to index.html."
  type        = string
}

variable "backend_domain_name" {
  description = "DNS hostname of the existing ALB used as the backend origin."
  type        = string
}

variable "backend_origin_id" {
  description = "Existing CloudFront label connecting backend behaviors to the ALB origin."
  type        = string
}

variable "web_acl_arn" {
  description = "ARN of the existing CloudFront-scoped WAF web ACL; its rules are managed separately."
  type        = string
}

variable "distribution_tags" {
  description = "Existing tags on the shared frontend/backend CloudFront distribution."
  type        = map(string)
}
