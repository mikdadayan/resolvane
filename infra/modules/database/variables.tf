variable "subnet_ids" {
  description = "Database subnet IDs supplied by the environment."
  type        = list(string)
}

variable "security_group_id" {
  description = "Existing database security group ID supplied by the environment."
  type        = string
}

variable "kms_key_arn" {
  description = "Existing KMS key ARN used for database storage and Performance Insights."
  type        = string
}
