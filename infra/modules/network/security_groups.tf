resource "aws_security_group" "endpoints" {
  name        = "resolvane-testing-endpoints-sg"
  description = "Allow backend HTTPS access to private AWS endpoints"
  vpc_id      = aws_vpc.testing.id
}

resource "aws_security_group" "backend" {
  name        = "resolvane-testing-backend-sg"
  description = "Testing backend and migration tasks"
  vpc_id      = aws_vpc.testing.id

  tags = {
    Project     = "resolvane"
    Environment = "testing"
  }
}

resource "aws_security_group" "alb" {
  name        = "resolvane-testing-alb-sg"
  description = "Public access to the testing load balancer"
  vpc_id      = aws_vpc.testing.id

  tags = {
    Project     = "resolvane"
    Environment = "testing"
  }
}

resource "aws_security_group" "database" {
  name        = "resolvane-testing-db-sg"
  description = "Controls access to the testing PostgreSQL database"
  vpc_id      = aws_vpc.testing.id

  tags = {
    Name        = "resolvane-testing-db-sg"
    Environment = "testing"
  }
}
