variable "region" {
  description = "The AWS region to deploy resources in"
  type        = string
  default     = "eu-west-2"
}

variable "project" {
  description = "The name of the project"
  type        = string
  default     = "three-tier-terraform"
}

variable "vpc_cidr" {
  description = "The CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "instance_type" {
  description = "The EC2 instance type for the application servers"
  type        = string
  default     = "t3.micro"
}

variable "db_instance_type" {
  description = "The RDS instance type for the database"
  type        = string
  default     = "db.t3.micro"
}

variable "db_name" {
  description = "The name of the database"
  type        = string
  default     = "myappdb"
}

variable "asg_min" {
  description = "The minimum number of instances in the Auto Scaling Group"
  type        = number
  default     = 2
}

variable "asg_max" {
  description = "The maximum number of instances in the Auto Scaling Group"
  type        = number
  default     = 4
}

variable "asg_desired" {
  description = "The desired number of instances in the Auto Scaling Group"
  type        = number
  default     = 2
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
}
