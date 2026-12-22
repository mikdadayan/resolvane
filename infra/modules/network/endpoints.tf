resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.testing.id
  service_name      = "com.amazonaws.eu-north-1.s3"
  vpc_endpoint_type = "Gateway"
  ip_address_type   = "ipv4"

  tags = {
    Name        = "resolvane-testing-s3"
    Environment = "testing"
    Project     = "resolvane"
    ManagedBy   = "manual"
  }
}

resource "aws_vpc_endpoint_route_table_association" "s3_backend_association" {
  vpc_endpoint_id = aws_vpc_endpoint.s3.id
  route_table_id  = aws_route_table.backend.id
}

resource "aws_vpc_endpoint" "ecr_api" {
  vpc_id              = aws_vpc.testing.id
  service_name        = "com.amazonaws.eu-north-1.ecr.api"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  ip_address_type     = "ipv4"

  # Preserve the existing placement during import; review separately.
  subnet_ids = [
    aws_subnet.backend_a.id,
    aws_subnet.public_b.id,
  ]

  security_group_ids = [aws_security_group.endpoints.id]

  dns_options {
    dns_record_ip_type = "ipv4"
  }

  tags = {
    Name = "resolvane-testing-ecr-api"
  }
}

resource "aws_vpc_endpoint" "ecr_dkr" {
  vpc_id              = aws_vpc.testing.id
  service_name        = "com.amazonaws.eu-north-1.ecr.dkr"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  ip_address_type     = "ipv4"

  subnet_ids = [
    aws_subnet.backend_a.id,
    aws_subnet.backend_b.id,
  ]

  security_group_ids = [aws_security_group.endpoints.id]

  dns_options {
    dns_record_ip_type = "ipv4"
  }

  tags = {
    Name = "resolvane-testing-ecr-dkr"
  }
}

resource "aws_vpc_endpoint" "secretsmanager" {
  vpc_id              = aws_vpc.testing.id
  service_name        = "com.amazonaws.eu-north-1.secretsmanager"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  ip_address_type     = "ipv4"

  subnet_ids = [
    aws_subnet.backend_a.id,
    aws_subnet.backend_b.id,
  ]

  security_group_ids = [aws_security_group.endpoints.id]

  dns_options {
    dns_record_ip_type = "ipv4"
  }

  tags = {
    Name = "resolvane-testing-secretsmanager"
  }
}

resource "aws_vpc_endpoint" "logs" {
  vpc_id              = aws_vpc.testing.id
  service_name        = "com.amazonaws.eu-north-1.logs"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  ip_address_type     = "ipv4"

  subnet_ids = [
    aws_subnet.backend_a.id,
    aws_subnet.backend_b.id,
  ]

  security_group_ids = [aws_security_group.endpoints.id]

  dns_options {
    dns_record_ip_type = "ipv4"
  }

  tags = {
    Name = "resolvane-testing-logs"
  }
}
