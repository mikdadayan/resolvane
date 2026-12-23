resource "aws_s3_bucket" "assets" {
  bucket = var.bucket_name

  # Release workflows manage objects. Adopt bucket configuration separately.
  lifecycle {
    prevent_destroy = true
  }
}
