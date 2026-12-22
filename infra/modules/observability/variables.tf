variable "backend_log_group_name" {
  description = "Name of the existing backend CloudWatch log group."
  type        = string
}

variable "backend_log_retention_days" {
  description = "Number of days CloudWatch retains backend log events."
  type        = number
}
