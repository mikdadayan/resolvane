resource "aws_secretsmanager_secret" "backend" {
  name = var.backend_secret_name

  # Terraform request controls, not properties returned by DescribeSecret.
  recovery_window_in_days        = 30
  force_overwrite_replica_secret = false

  # Manage metadata only. Do not declare or read secret-value versions here.
  lifecycle {
    prevent_destroy = true
  }
}
