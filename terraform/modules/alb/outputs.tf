output "dns_name" {
  description = "The DNS name of the ALB"
  value       = aws_lb.this.dns_name
}

output "arn_suffix" {
  description = "The ARN suffix of the ALB"
  value       = aws_lb.this.arn_suffix
}

# The target group can only be attached to an Auto Scaling Group once it is
# connected to a listener, so this output waits for the listeners.
output "target_group_arn" {
  description = "The ARN of the target group"
  value       = aws_lb_target_group.app.arn

  depends_on = [
    aws_lb_listener.https,
    aws_lb_listener.http_redirect
  ]
}

output "target_group_arn_suffix" {
  description = "The ARN suffix of the target group"
  value       = aws_lb_target_group.app.arn_suffix
}