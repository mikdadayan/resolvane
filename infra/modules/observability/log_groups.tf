resource "aws_cloudwatch_log_group" "backend" {
  name              = var.backend_log_group_name
  retention_in_days = var.backend_log_retention_days
  log_group_class   = "STANDARD"
}
