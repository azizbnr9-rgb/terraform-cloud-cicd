# Environnement dev : dimensionnement minimal, déploiement automatique depuis main.
# Aucun secret ici (le mot de passe RDS est géré par Secrets Manager).
environment = "dev"
owner       = "mohamed-aziz-bannour"
aws_region  = "us-east-1"

vpc_cidr            = "10.20.0.0/16"
public_subnet_cidrs = ["10.20.1.0/24", "10.20.2.0/24"]
app_subnet_cidrs    = ["10.20.11.0/24", "10.20.12.0/24"]
db_subnet_cidrs     = ["10.20.21.0/24", "10.20.22.0/24"]
single_nat_gateway  = true

instance_type = "t3.micro"
min_size      = 2
max_size      = 4

db_instance_class          = "db.t3.micro"
db_multi_az                = false
db_backup_retention_period = 1
db_deletion_protection     = false

force_destroy_bucket    = true
alb_deletion_protection = false

# AWS Academy Learner Lab : pas de création de rôle IAM possible.
create_iam_role                = false
existing_instance_profile_name = "LabInstanceProfile"
create_buckets_with_cli        = true # SCP Learner Lab sur s3:GetBucketObjectLockConfiguration
