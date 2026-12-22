variable "alb_name" {
  description = "Name of the existing backend Application Load Balancer."
  type        = string
}

variable "target_group_name" {
  description = "Name of the existing backend target group."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID supplied by the network module."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs supplied by the network module."
  type        = set(string)
}

variable "security_group_id" {
  description = "ALB security group ID supplied by the network module."
  type        = string
}

variable "tags" {
  description = "Existing ALB tags supplied by the environment."
  type        = map(string)
}
