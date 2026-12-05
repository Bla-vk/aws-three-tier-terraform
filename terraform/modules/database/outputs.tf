output "endpoint" {
  description = "The address of the database"
  value       = aws_db_instance.this.address
}

output "secret_arn" {
  description = "The ARN of the secret containing the database master password"
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}