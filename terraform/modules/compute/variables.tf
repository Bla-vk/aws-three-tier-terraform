variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "region" {
  description = "AWS region, passed to the app"
  type        = string
}

variable "ami_id" {
  description = "AMI for the app servers"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
}

variable "app_subnet_ids" {
  description = "Subnets the app servers run in"
  type        = list(string)
}

variable "app_sg_id" {
  description = "Security group for the app servers"
  type        = string
}

variable "target_group_arn" {
  description = "Target group the servers register with"
  type        = string
}

variable "asg_min" {
  description = "Minimum number of servers"
  type        = number
}

variable "asg_desired" {
  description = "Desired number of servers"
  type        = number
}

variable "asg_max" {
  description = "Maximum number of servers"
  type        = number
}

variable "db_host" {
  description = "Address of the database"
  type        = string
}

variable "db_name" {
  description = "Name of the database"
  type        = string
}

variable "db_secret_arn" {
  description = "ARN of the secret that holds the database password"
  type        = string
}

variable "app_py" {
  description = "Contents of app.py"
  type        = string
}

variable "app_requirements" {
  description = "Contents of requirements.txt"
  type        = string
}