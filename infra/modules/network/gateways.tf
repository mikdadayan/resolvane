resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.testing.id

  tags = {
    Name        = "resolvane-testing-igw"
    Environment = "testing"
    Project     = "resolvane"
  }
}

resource "aws_eip" "nat_a" {
  domain = "vpc"
}

resource "aws_nat_gateway" "main_nat" {
  allocation_id     = aws_eip.nat_a.id
  subnet_id         = aws_subnet.public_a.id
  connectivity_type = "public"

  tags = {
    Name        = "resolvane-testing-nat-a"
    Environment = "testing"
  }

  depends_on = [aws_internet_gateway.main]
}
