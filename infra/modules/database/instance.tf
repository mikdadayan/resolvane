resource "aws_db_instance" "main" {
  identifier     = "resolvane-testing-db"
  engine         = "postgres"
  engine_version = "17.11"
  instance_class = "db.t4g.micro"
  db_name        = "resolvane"
  username       = "resolvane_admin"
  port           = 5432

  allocated_storage = 20
  storage_type      = "gp2"
  storage_encrypted = true
  kms_key_id        = var.kms_key_arn

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.security_group_id]
  availability_zone      = "eu-north-1a"
  multi_az               = false
  publicly_accessible    = false
  network_type           = "IPV4"

  parameter_group_name = "default.postgres17"
  option_group_name    = "default:postgres-17"
  ca_cert_identifier   = "rds-ca-rsa2048-g1"

  backup_retention_period    = 1
  backup_window              = "00:29-00:59"
  maintenance_window         = "mon:06:19-mon:06:49"
  auto_minor_version_upgrade = true
  copy_tags_to_snapshot      = true
  deletion_protection        = false
  engine_lifecycle_support   = "open-source-rds-extended-support-disabled"

  # Preserve the provider's import default, not a setting read from AWS.
  # Review final-snapshot policy before enabling Terraform-managed deletion.
  skip_final_snapshot = true

  monitoring_interval                   = 0
  performance_insights_enabled          = true
  performance_insights_retention_period = 7
  performance_insights_kms_key_id       = var.kms_key_arn
  database_insights_mode                = "standard"
  iam_database_authentication_enabled   = false
  enabled_cloudwatch_logs_exports       = []

  # Import the existing instance without managing or retrieving its password.
  # A fresh database deployment needs a separate credential provisioning design.
  lifecycle {
    prevent_destroy = true

    # AWS cannot return this request-only flag during import. Preserve its
    # unset imported state without an update; revisit when managing changes.
    ignore_changes = [apply_immediately]
  }
}
