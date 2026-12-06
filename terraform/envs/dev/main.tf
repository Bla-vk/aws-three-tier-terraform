module "network" {
  source = "../../modules/network"

  name_prefix = local.name_prefix
  vpc_cidr    = var.vpc_cidr
  azs         = local.azs
}

module "security" {
  source = "../../modules/security"

  name_prefix = local.name_prefix
  vpc_id      = module.network.vpc_id
}

module "alb" {
  source = "../../modules/alb"

  name_prefix       = local.name_prefix
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  alb_sg_id         = module.security.alb_sg_id
  certificate_arn   = aws_acm_certificate.alb.arn
}

module "database" {
  source = "../../modules/database"

  name_prefix       = local.name_prefix
  db_subnet_ids     = module.network.db_subnet_ids
  db_sg_id          = module.security.db_sg_id
  db_instance_class = var.db_instance_type
  db_name           = var.db_name
}

module "compute" {
  source = "../../modules/compute"

  name_prefix      = local.name_prefix
  region           = var.region
  ami_id           = data.aws_ssm_parameter.al2023.value
  instance_type    = var.instance_type
  app_subnet_ids   = module.network.app_subnet_ids
  app_sg_id        = module.security.app_sg_id
  target_group_arn = module.alb.target_group_arn
  asg_min          = var.asg_min
  asg_desired      = var.asg_desired
  asg_max          = var.asg_max
  db_host          = module.database.endpoint
  db_name          = var.db_name
  db_secret_arn    = module.database.secret_arn
  app_py           = file("${path.root}/../../../app/app.py")
  app_requirements = file("${path.root}/../../../app/requirements.txt")

  # The app servers install packages through the NAT gateways at boot,
  # so the whole network (routes and NAT) must exist before they start.
  depends_on = [module.network]
}

