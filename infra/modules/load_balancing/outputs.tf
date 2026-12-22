output "backend_target_group_arn" {
  description = "Backend target group ARN, ready for ECS service registration."
  value       = aws_lb_target_group.backend.arn

  # ECS requires the target group to be associated with an ALB before service creation.
  depends_on = [aws_lb_listener.http]
}

output "backend_domain_name" {
  description = "ALB DNS hostname for the CloudFront backend origin."
  value       = aws_lb.backend.dns_name
}
