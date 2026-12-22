resource "aws_db_subnet_group" "main" {
  name        = "resolvane-testing-db-subnet-group"
  description = "Private subnets for the testing PostgreSQL database"
  subnet_ids  = var.subnet_ids
}
