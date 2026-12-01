module "network" {
  source = "../../modules/network"

  name_prefix = local.name_prefix
  vpc_cidr    = local.vpc_cidr
  azs         = local.azs
}