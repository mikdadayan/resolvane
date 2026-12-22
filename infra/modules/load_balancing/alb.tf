resource "aws_lb" "backend" {
  name               = var.alb_name
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  subnets            = var.public_subnet_ids
  security_groups    = [var.security_group_id]

  idle_timeout                     = 60
  client_keep_alive                = 3600
  enable_deletion_protection       = false
  enable_http2                     = true
  enable_cross_zone_load_balancing = true

  drop_invalid_header_fields                  = false
  preserve_host_header                        = false
  xff_header_processing_mode                  = "append"
  enable_xff_client_port                      = false
  desync_mitigation_mode                      = "defensive"
  enable_waf_fail_open                        = false
  enable_tls_version_and_cipher_suite_headers = false
  enable_zonal_shift                          = false

  # S3 access, connection, and health-check logging are disabled in AWS.
  # No logging destination buckets are configured.
  tags = var.tags
}
