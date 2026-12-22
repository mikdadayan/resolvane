resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.backend.arn
  port              = 80
  protocol          = "HTTP"

  routing_http_response_server_enabled = true

  default_action {
    type             = "forward"
    order            = 1
    target_group_arn = aws_lb_target_group.backend.arn

    # Preserve both ARN representations returned by AWS during listener import.
    forward {
      target_group {
        arn    = aws_lb_target_group.backend.arn
        weight = 1
      }

      stickiness {
        enabled  = false
        duration = 3600
      }
    }
  }

  # No custom response headers or tags on the existing HTTP listener.
}
