variable "cluster_name" {
  description = "Name of the existing ECS cluster."
  type        = string
}

variable "capacity_providers" {
  description = "Existing capacity providers associated with the ECS cluster."
  type        = set(string)
}

variable "tags" {
  description = "Existing resource tags supplied by the environment."
  type        = map(string)
}

variable "task_family" {
  description = "Family of the existing backend task definition."
  type        = string
}

variable "backend_image" {
  description = "Backend image URI pinned to the inspected release digest."
  type        = string
}

variable "execution_role_arn" {
  description = "Execution role ARN supplied by the IAM module."
  type        = string
}

variable "backend_log_group_name" {
  description = "Container log destination supplied by the observability module."
  type        = string
}

variable "aws_region" {
  description = "AWS Region used by the container's awslogs driver."
  type        = string
}

variable "backend_secret_arn" {
  description = "Existing backend secret ARN; no secret values are supplied to Terraform."
  type        = string
}

variable "backend_environment" {
  description = "Non-secret environment variables from the inspected task definition."
  type = list(object({
    name  = string
    value = string
  }))
}

variable "service_name" {
  description = "Name of the existing backend ECS service."
  type        = string
}

variable "desired_task_count" {
  description = "Existing number of backend tasks maintained by the ECS service."
  type        = number
}

variable "backend_subnet_ids" {
  description = "Private backend subnet IDs supplied by the network module."
  type        = set(string)
}

variable "backend_security_group_id" {
  description = "Backend task security group ID supplied by the network module."
  type        = string
}

variable "backend_target_group_arn" {
  description = "Backend target group ARN supplied by the load-balancing module."
  type        = string
}
