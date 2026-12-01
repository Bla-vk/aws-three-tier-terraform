output "vpc_id" {
  description = "The ID of the VPC"
  value       = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "The IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "app_subnet_ids" {
  description = "The IDs of the app subnets"
  value       = aws_subnet.app[*].id
}

output "db_subnet_ids" {
  description = "The IDs of the database subnets"
  value       = aws_subnet.db[*].id
}