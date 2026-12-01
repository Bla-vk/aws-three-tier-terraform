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