variable "name_prefix" {
  description = "Prefix for naming resources"
  type        = string
}

variable "vpc_id" {
  description = "The ID of the VPC where the security groups will be created"
  type        = string
}

variable "app_port" {
  description = "The port on which the application will run"
  type        = number
  default     = 8000
}

variable "db_port" {
  description = "The port on which the database will run"
  type        = number
  default     = 3306
}