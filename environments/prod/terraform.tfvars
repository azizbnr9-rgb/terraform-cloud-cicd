# Environnement prod : haute disponibilité complète, apply uniquement depuis main
# après validation manuelle (GitHub Environment "prod" protégé).
environment = "prod"
owner       = "mohamed-aziz-bannour"
aws_region  = "us-east-1"

vpc_cidr            = "10.40.0.0/16"
public_subnet_cidrs = ["10.40.1.0/24", "10.40.2.0/24"]
app_subnet_cidrs    = ["10.40.11.0/24", "10.40.12.0/24"]
db_subnet_cidrs     = ["10.40.21.0/24", "10.40.22.0/24"]
single_nat_gateway  = false # une NAT par zone

instance_type = "t3.small"
min_size      = 2
max_size      = 6

db_instance_class          = "db.t3.small"
db_multi_az                = true
db_backup_retention_period = 7
db_deletion_protection     = true

force_destroy_bucket    = false
alb_deletion_protection = true

# Sur un compte AWS standard, passer create_iam_role à true (rôle au moindre privilège).
create_iam_role                = false
existing_instance_profile_name = "LabInstanceProfile"
create_buckets_with_cli        = true # SCP Learner Lab sur s3:GetBucketObjectLockConfiguration
