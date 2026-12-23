resource "aws_vpc" "testing" {
  cidr_block           = "10.10.0.0/16"
  instance_tenancy     = "default"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "resolvane-testing-vpc"
  }
}
