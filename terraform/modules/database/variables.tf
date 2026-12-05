variable "name_prefix" {
  description = "Prefix for naming resources"
  type        = string
}

variable "db_subnet_ids" {
  description = "Database subnets (at least 2 Availability zones)"
  type        = list(string)
}

variable "db_sg_id" {
  description = "Security group for the database"
  type        = string
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
}

variable "db_name" {
  description = "Name of the database created inside the instance"
  type        = string
}