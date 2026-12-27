output "instance_arn" {
  description = "Existing DB instance ARN for scoped Terraform permissions."
  value       = aws_db_instance.main.arn
}

output "subnet_group_arn" {
  description = "DB subnet group ARN for scoped Terraform permissions."
  value       = aws_db_subnet_group.main.arn
}

output "parameter_group_name" {
  description = "Referenced parameter group name; Terraform does not manage that group."
  value       = aws_db_instance.main.parameter_group_name
}

output "option_group_name" {
  description = "Referenced option group name; Terraform does not manage that group."
  value       = aws_db_instance.main.option_group_name
}

output "kms_key_arn" {
  description = "Existing encryption key ARN; Terraform does not administer this key."
  value       = var.kms_key_arn
}
