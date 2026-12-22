output "database_subnet_ids" {
  description = "IDs of the two database subnets, for use by the database module."
  value = [
    aws_subnet.db_a.id,
    aws_subnet.db_b.id,
  ]
}

output "database_security_group_id" {
  description = "ID of the security group that controls access to PostgreSQL."
  value       = aws_security_group.database.id
}

output "public_subnet_ids" {
  description = "IDs of the two public subnets used by the internet-facing ALB."
  value = [
    aws_subnet.public_a.id,
    aws_subnet.public_b.id,
  ]
}

output "alb_security_group_id" {
  description = "ID of the existing ALB security group."
  value       = aws_security_group.alb.id
}

output "vpc_id" {
  description = "ID of the existing VPC, for resources in other modules."
  value       = aws_vpc.testing.id
}

output "backend_subnet_ids" {
  description = "IDs of the two private backend subnets used by ECS service tasks."
  value = [
    aws_subnet.backend_a.id,
    aws_subnet.backend_b.id,
  ]
}

output "backend_security_group_id" {
  description = "ID of the security group applied to backend task network interfaces."
  value       = aws_security_group.backend.id
}
