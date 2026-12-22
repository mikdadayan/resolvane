resource "aws_lb_target_group" "backend" {
  name             = var.target_group_name
  vpc_id           = var.vpc_id
  target_type      = "ip"
  ip_address_type  = "ipv4"
  protocol         = "HTTP"
  protocol_version = "HTTP1"
  port             = 3000

  deregistration_delay              = 300
  slow_start                        = 0
  load_balancing_algorithm_type     = "round_robin"
  load_balancing_anomaly_mitigation = "off"
  load_balancing_cross_zone_enabled = "use_load_balancer_configuration"

  health_check {
    enabled             = true
    protocol            = "HTTP"
    port                = "traffic-port"
    path                = "/health"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 5
    unhealthy_threshold = 2
  }

  stickiness {
    enabled         = false
    type            = "lb_cookie"
    cookie_duration = 86400
  }

  target_group_health {
    dns_failover {
      minimum_healthy_targets_count      = "1"
      minimum_healthy_targets_percentage = "off"
    }

    unhealthy_state_routing {
      minimum_healthy_targets_count      = 1
      minimum_healthy_targets_percentage = "off"
    }
  }

  # No tags on the existing target group. ECS manages task IP registrations.
}
