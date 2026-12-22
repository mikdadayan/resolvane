resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.testing.id
  cidr_block              = "10.10.1.0/24"
  availability_zone       = "eu-north-1a"
  map_public_ip_on_launch = false

  tags = {
    Name        = "resolvane-testing-public-a"
    Environment = "testing"
    Project     = "resolvane"
  }
}

resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.testing.id
  cidr_block              = "10.10.2.0/24"
  availability_zone       = "eu-north-1b"
  map_public_ip_on_launch = false

  tags = {
    Name        = "resolvane-testing-public-b"
    Environment = "testing"
    Project     = "resolvane"
  }
}

resource "aws_subnet" "backend_a" {
  vpc_id                  = aws_vpc.testing.id
  cidr_block              = "10.10.11.0/24"
  availability_zone       = "eu-north-1a"
  map_public_ip_on_launch = false

  tags = {
    Name        = "resolvane-testing-backend-a"
    Environment = "testing"
    Project     = "resolvane"
  }
}

resource "aws_subnet" "backend_b" {
  vpc_id                  = aws_vpc.testing.id
  cidr_block              = "10.10.12.0/24"
  availability_zone       = "eu-north-1b"
  map_public_ip_on_launch = false

  tags = {
    Name        = "resolvane-testing-backend-b"
    Environment = "testing"
    Project     = "resolvane"
  }
}

resource "aws_subnet" "db_a" {
  vpc_id                  = aws_vpc.testing.id
  cidr_block              = "10.10.21.0/24"
  availability_zone       = "eu-north-1a"
  map_public_ip_on_launch = false

  tags = {
    Name        = "resolvane-testing-db-a"
    Environment = "testing"
    Project     = "resolvane"
  }
}

resource "aws_subnet" "db_b" {
  vpc_id                  = aws_vpc.testing.id
  cidr_block              = "10.10.22.0/24"
  availability_zone       = "eu-north-1b"
  map_public_ip_on_launch = false

  tags = {
    Name        = "resolvane-testing-db-b"
    Environment = "testing"
    Project     = "resolvane"
  }
}
