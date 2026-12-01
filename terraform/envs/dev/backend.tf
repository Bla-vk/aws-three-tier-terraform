terraform {
  backend "s3" {
    bucket       = "three-tier-terraform-tfstate-5634fab6"
    key          = "dev/terraform.tfstate"
    region       = "eu-west-2"
    encrypt      = true
    use_lockfile = true
  }
}