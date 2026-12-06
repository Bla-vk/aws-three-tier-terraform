output "alb_dns_name" {
  description = "Public address of the load balancer"
  value       = module.alb.dns_name
}

output "db_endpoint" {
  description = "Address of the RDS instance (private)"
  value       = module.database.endpoint
}

output "db_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the database password"
  value       = module.database.secret_arn
  sensitive   = true
}