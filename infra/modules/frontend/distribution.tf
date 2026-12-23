resource "aws_cloudfront_distribution" "main" {
  enabled             = true
  comment             = ""
  default_root_object = "index.html"
  price_class         = "PriceClass_All"
  http_version        = "http2"
  is_ipv6_enabled     = true
  web_acl_id          = var.web_acl_arn
  tags                = var.distribution_tags

  origin {
    origin_id           = var.backend_origin_id
    domain_name         = var.backend_domain_name
    connection_attempts = 3
    connection_timeout  = 10

    custom_origin_config {
      http_port                = 80
      https_port               = 443
      origin_protocol_policy   = "http-only"
      origin_read_timeout      = 30
      origin_keepalive_timeout = 5
      ip_address_type          = "ipv4"
      # Preserve the existing values; HTTP-only does not use these TLS protocols.
      origin_ssl_protocols = ["SSLv3", "TLSv1", "TLSv1.1", "TLSv1.2"]
    }

  }

  origin {
    origin_id                = aws_s3_bucket.assets.bucket_regional_domain_name
    domain_name              = aws_s3_bucket.assets.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.assets.id
    connection_attempts      = 3
    connection_timeout       = 10

    # OAC replaces the legacy S3 Origin Access Identity block.
  }

  default_cache_behavior {
    target_origin_id         = aws_s3_bucket.assets.bucket_regional_domain_name
    viewer_protocol_policy   = "https-only"
    allowed_methods          = ["GET", "HEAD"]
    cached_methods           = ["GET", "HEAD"]
    compress                 = true
    cache_policy_id          = data.aws_cloudfront_cache_policy.caching_disabled.id
    origin_request_policy_id = data.aws_cloudfront_origin_request_policy.all_viewer_except_host.id

    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.spa_routing.arn
    }

    grpc_config {
      enabled = false
    }
  }

  # Preserve the order returned by AWS: /api/* first, then /health.
  ordered_cache_behavior {
    path_pattern             = "/api/*"
    target_origin_id         = var.backend_origin_id
    viewer_protocol_policy   = "https-only"
    allowed_methods          = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods           = ["GET", "HEAD"]
    compress                 = true
    cache_policy_id          = data.aws_cloudfront_cache_policy.caching_disabled.id
    origin_request_policy_id = data.aws_cloudfront_origin_request_policy.all_viewer_except_host.id

    grpc_config {
      enabled = false
    }
  }

  ordered_cache_behavior {
    path_pattern             = "/health"
    target_origin_id         = var.backend_origin_id
    viewer_protocol_policy   = "https-only"
    allowed_methods          = ["GET", "HEAD"]
    cached_methods           = ["GET", "HEAD"]
    compress                 = true
    cache_policy_id          = data.aws_cloudfront_cache_policy.caching_disabled.id
    origin_request_policy_id = data.aws_cloudfront_origin_request_policy.all_viewer_except_host.id

    grpc_config {
      enabled = false
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
    minimum_protocol_version       = "TLSv1"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}
