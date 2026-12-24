resource "aws_s3_bucket" "terraform_state" {
  bucket        = "resolvane-terraform-state-808291452215"
  force_destroy = false

  tags = {
    Project = "resolvane"
    Purpose = "terraform-state"
  }

  lifecycle {
    prevent_destroy = true
  }
}
