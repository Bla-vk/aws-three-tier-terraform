provider "aws" {
  region = var.region

  default_tags {
    tags = {
      project     = var.project
      Environment = "dev"
      ManagedBy   = "terraform"
    }
  }
}