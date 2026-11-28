data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"
  azs         = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    Owner       = var.owner
    ManagedBy   = "Terraform"
  }
}

check "subnets_match_azs" {
  assert {
    condition = (
      length(var.public_subnet_cidrs) == var.az_count &&
      length(var.app_subnet_cidrs) == var.az_count &&
      length(var.db_subnet_cidrs) == var.az_count
    )
    error_message = "Chaque liste de sous-réseaux doit contenir exactement az_count CIDR."
  }
}

# Ordre logique : réseau -> stockage -> sécurité -> load balancer -> calcul -> base.
# Les dépendances passent uniquement par les sorties des modules (aucun depends_on implicite).

module "network" {
  source = "../../modules/network"

  name_prefix         = local.name_prefix
  vpc_cidr            = var.vpc_cidr
  azs                 = local.azs
  public_subnet_cidrs = var.public_subnet_cidrs
  app_subnet_cidrs    = var.app_subnet_cidrs
  db_subnet_cidrs     = var.db_subnet_cidrs
  single_nat_gateway  = var.single_nat_gateway
}

module "storage" {
  source = "../../modules/storage"

  name_prefix            = local.name_prefix
  force_destroy          = var.force_destroy_bucket
  create_bucket_with_cli = var.create_buckets_with_cli
}

module "security" {
  source = "../../modules/security"

  name_prefix                    = local.name_prefix
  vpc_id                         = module.network.vpc_id
  alb_ingress_cidrs              = var.alb_ingress_cidrs
  db_port                        = 5432
  create_iam_role                = var.create_iam_role
  existing_instance_profile_name = var.create_iam_role ? null : var.existing_instance_profile_name
  app_bucket_arn                 = module.storage.bucket_arn
}

module "load_balancer" {
  source = "../../modules/load-balancer"

  name_prefix         = local.name_prefix
  vpc_id              = module.network.vpc_id
  public_subnet_ids   = module.network.public_subnet_ids
  security_group_id   = module.security.alb_security_group_id
  certificate_arn     = var.certificate_arn
  deletion_protection = var.alb_deletion_protection
  access_logs_bucket  = module.storage.bucket_id
  access_logs_prefix  = module.storage.alb_logs_prefix
}

module "compute" {
  source = "../../modules/compute"

  name_prefix           = local.name_prefix
  project_name          = var.project_name
  environment           = var.environment
  app_subnet_ids        = module.network.app_subnet_ids
  security_group_id     = module.security.app_security_group_id
  instance_profile_name = module.security.instance_profile_name
  target_group_arns     = [module.load_balancer.target_group_arn]
  instance_type         = var.instance_type
  min_size              = var.min_size
  max_size              = var.max_size
  tags                  = local.common_tags
}

module "database" {
  source = "../../modules/database"

  name_prefix             = local.name_prefix
  db_subnet_ids           = module.network.db_subnet_ids
  security_group_id       = module.security.db_security_group_id
  db_instance_class       = var.db_instance_class
  multi_az                = var.db_multi_az
  backup_retention_period = var.db_backup_retention_period
  deletion_protection     = var.db_deletion_protection
  skip_final_snapshot     = !var.db_deletion_protection
}
