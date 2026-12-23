resource "aws_route_table" "database" {
  vpc_id = aws_vpc.testing.id

  tags = {
    Name        = "resolvane-testing-db-rt"
    Environment = "testing"
    Project     = "resolvane"
  }
}

resource "aws_route_table_association" "db_a_association" {
  subnet_id      = aws_subnet.db_a.id
  route_table_id = aws_route_table.database.id
}

resource "aws_route_table_association" "db_b_association" {
  subnet_id      = aws_subnet.db_b.id
  route_table_id = aws_route_table.database.id
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.testing.id

  tags = {
    Name        = "resolvane-testing-public-rt"
    Environment = "testing"
    Project     = "resolvane"
  }
}

resource "aws_route_table_association" "public_a_association" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_b_association" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "backend" {
  vpc_id = aws_vpc.testing.id

  tags = {
    Name        = "resolvane-testing-backend-rt"
    Environment = "testing"
    Project     = "resolvane"
  }
}

resource "aws_route_table_association" "backend_a_association" {
  subnet_id      = aws_subnet.backend_a.id
  route_table_id = aws_route_table.backend.id
}

resource "aws_route_table_association" "backend_b_association" {
  subnet_id      = aws_subnet.backend_b.id
  route_table_id = aws_route_table.backend.id
}
