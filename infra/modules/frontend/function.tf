resource "aws_cloudfront_function" "spa_routing" {
  name    = var.spa_routing_function_name
  runtime = "cloudfront-js-2.0"
  comment = ""
  publish = true
  # AWS's existing source has no final newline; keep the local JS file conventional.
  code = chomp(file("${path.module}/spa-routing.js"))

  lifecycle {
    # Import-only: avoid republishing the existing LIVE function.
    # Remove before managing function updates; ignored publish may remain unset.
    ignore_changes = [publish]
  }
}
