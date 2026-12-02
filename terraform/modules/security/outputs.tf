output "alb_sg_id" {
  description = "The ID of the load balancer security group"
  value       = aws_security_group.alb.id
}

output "app_sg_id" {
  description = "ID of the app servers security group"
  value       = aws_security_group.app.id
}

output "db_sg_id" {
  description = "ID of the database servers security group"
  value       = aws_security_group.db.id
}