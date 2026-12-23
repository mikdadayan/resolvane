resource "aws_cloudfront_origin_access_control" "assets" {
  name                              = var.origin_access_control_name
  description                       = ""
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}
