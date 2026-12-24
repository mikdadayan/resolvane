terraform {
  backend "s3" {
    bucket              = "resolvane-terraform-state-808291452215"
    key                 = "bootstrap/terraform.tfstate"
    region              = "eu-north-1"
    encrypt             = true
    use_lockfile        = true
    allowed_account_ids = ["808291452215"]
  }
}
